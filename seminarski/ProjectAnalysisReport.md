# Izveštaj o analizi projekta Apache Commons CSV

- **Autor:** Blagoje Rozgić
- **Projekat:** [Apache Commons CSV](https://github.com/apache/commons-csv), verzija 1.14.1
- **Commit:** `e14ef86d34211f9d1b9b6040c5f6dbafc93ba907` (oznaka `rel/commons-csv-1.14.1`)
- **Okruženje:** Ubuntu (WSL i kontejner), OpenJDK 17/21, Maven 3.9

## 1. O projektu

Commons CSV je mala, zrela biblioteka: ~5 500 bajtkod instrukcija i 746 grana u glavnom kodu
(podaci iz JaCoCo-a). Arhitektura je jednostavna:

| Klasa | Uloga |
|---|---|
| `CSVFormat` | nepromenljiv opis formata (delimiter, navodnici, escape, zaglavlje ...); pravi se preko `Builder`-a |
| `Lexer` + `ExtendedBufferedReader` | čitanje znak po znak i podela na tokene (vrednost, kraj zapisa, komentar) |
| `CSVParser` | od tokena pravi `CSVRecord`-e; jednoprolazni iterator |
| `CSVRecord` | jedan zapis: niz vrednosti + broj zapisa + mapa zaglavlja (preko parsera) |
| `CSVPrinter` | pisanje zapisa; od verzije 1.10 je bezbedan za više niti (`ReentrantLock`) |

Zbog toga su najzanimljivija mesta za analizu: (1) **round-trip** pisanje → čitanje za razne
formate, (2) **retke grane** u leksičkoj analizi (escape sekvence, višeznakovni delimiter) i
(3) **performanse** parsiranja i ispisa velikih fajlova.

## 2. Jedinični testovi i pokrivenost koda (JUnit 5 + JaCoCo)

**Folder:** `unit_tests/`

Postojeći testovi projekta pokreću se skriptom `run_tests.sh`: **923 testa, 0 grešaka,
11 preskočenih**. U kodu ima 497 `@Test` anotacija; razlika potiče od parametrizovanih testova.

`run_coverage.sh` meri pokrivenost dva puta: samo sa testovima projekta, pa sa njima i
našom klasom `tests/org/apache/commons/csv/SeminarskiTest.java`:

| Metrika | Pre | Posle |
|---|---|---|
| Instrukcije | 99.06% (52 promašene) | 99.22% (43) |
| **Grane** | **97.59% (18 promašenih)** | **98.53% (11)** |
| Linije | 99.59% (5) | 99.67% (4) |

Kako su biran novi testovi: u JaCoCo HTML izveštaju (`rezultati/jacoco_pre/`) pregledane su
žute i crvene grane. Za svaku je napisan test koji je namerno pokriva:

- štampanje `Reader`-a čiji sadržaj sadrži **višeznakovni delimiter** (svaki znak delimitera dobija escape);
- `Lexer.readEscape` za sve poznate sekvence (`\r \n \t \b \f`), za nepoznat znak i za kraj ulaza
  (u kodu postoji `TODO` na tom mestu, `Lexer.java:470`);
- „nepotpun“ escape delimitera (poklapa se samo prvi znak višeznakovnog delimitera);
- `skipHeaderRecord` nad praznim ulazom, `toString` formata bez navodnika.

Preostalih 11 grana su uglavnom odbrambene provere (`null` vrednosti u privatnim metodama,
grane do kojih javni API ne može da dođe).

**NALAZ 1 (InputStream).** `CSVFormat.print` vrednost tipa `InputStream` upisuje kao Base64
(`CSVFormat.java:2154–2166`). Za to koristi `Base64OutputStream` iz commons-codec-a, koji na
kraj dodaje `\r\n`. Za ulaz `"hi"` upisuje se `aGk=\r\n`. Ako format nema navodnike, ovaj CRLF
**prelama zapis**, pa se `[x, <InputStream>, y]` posle čitanja vraća kao dva zapisa:
`[x, aGk=]` i `[, y]`. Test `inputStreamDodajeCrLfNaKraj` dokumentuje trenutno ponašanje, a
test `inputStreamZapisSeCitaKaoJedanRed` (označen sa `@Disabled`) opisuje očekivano.

## 3. Fuzz testiranje (Jazzer)

**Folder:** `jazzer/`

Jazzer (libFuzzer za JVM) generiše ulaze vođen pokrivenošću koda. Napisana su tri fuzz testa
(`CsvFuzzTest.java`):

1. **parser ne puca** na proizvoljnom tekstu (dozvoljen je samo dokumentovan izuzetak);
2. **round-trip** u DEFAULT formatu: `CSVPrinter` pa `CSVParser` vraća istu listu;
3. **round-trip sa proizvoljnim formatom:** fuzzer bira delimiter (i višeznakovni), navodnike i escape.

**NALAZ 2 (izgubljen zapis).** U trećem testu fuzzer je odmah našao kontraprimer: format bez
navodnika i zapis sa jednom praznom vrednošću `[""]`. `CSVPrinter` ga upisuje kao prazan red
`\r\n`. Parser prazne redove preskače, pa se pročita **nula zapisa**. Podaci se gube bez ikakve
greške. Sa navodnicima se upisuje `""\r\n` i sve radi. Ovaj slučaj se u testu preskače, da bi
fuzzer mogao da traži druge greške.

Posle toga, po 60 s fuzzovanja po testu (~1.8–2.3 miliona izvršenja po testu, vidi `rezultati/sazetak.txt`)
nije bilo novih nalaza. To govori u prilog robusnosti parsera, ali **nije dokaz** ispravnosti.

## 4. Profajliranje (Java Flight Recorder + JDK Mission Control)

**Folder:** `jfr/`

Opterećenje `CsvWorkload` (samo javni API) u krug parsira, čita po zaglavlju i ponovo ispisuje
fajl `CSV-198/optd_por_public.csv` iz test resursa projekta (8.5 MB, 18 761 zapis, 44 kolone).
JFR snima 30 s sa podešavanjem `profile`, a skripta iz snimka izvlači CPU uzorke, alokacije,
GC i zaključavanja. Snimak `rezultati/csv.jfr` se otvara u JMC-u.

- **CPU:** najtoplija metoda je `Lexer.parseSimpleToken` (linije 430/432: `append` znaka i
  `reader.read()`), sa ~40–55% uzoraka. Sledi `CSVParser.addRecordValue` (`toString` vrednosti
  i dodavanje u listu).
- **Alokacije:** desetine GB za 30 s (`byte[]`, `String`, `char[]`), jer svaka vrednost postaje
  novi `String`. **GC nije usko grlo:** ukupne pauze su ~0.5% vremena.
- **Zaključavanje:** `CSVPrinter.print` uzima i otpušta `ReentrantLock` za **svaku vrednost**
  (~9% CPU uzoraka), iako nema nadmetanja (0 događaja `JavaMonitorEnter`/`ThreadPark`).

**Hipoteza iz snimka, proverena merenjem (`PrinterAB`):** ispis istih zapisa preko
`CSVFormat.printRecord(Appendable, ...)`, koji nema lock po vrednosti, je **~1.5× brži** od
`CSVPrinter.printRecord`, a izlaz je bajt-po-bajt identičan. Ovo nije greška, već merljiva
cena bezbednosti za više niti. Za jednonitni masovni ispis to je korisna informacija.

Napomena o metodi: JFR uzorkuje, pa procenti variraju između pokretanja (npr. ±10% za jednu
liniju). Zaključci se zato oslanjaju na redosled i red veličine, a hipoteza se proverava
posebnim merenjem.

## 5. Statička analiza bajtkoda (SpotBugs)

**Folder:** `spotbugs/`

SpotBugs (4.9.3) je pokrenut na dva načina:

| | Konfiguracija projekta | Pun režim |
|---|---|---|
| Način | `mvn spotbugs:check` | samostalno, `-effort:max -low` |
| Filter | `spotbugs-exclude-filter.xml` iz projekta | bez filtera |
| Nalaza | **0** | **9** |

Svih 9 nalaza je ručno pregledano (trijaža), a tabela je u `spotbugs/README.md`. Ukratko:

- 4× `EI_EXPOSE_REP`: tri su namerna, a jedan je **lažno pozitivan** (`CSVFormat` je
  nepromenljiv, pa deljenje reference nije opasno);
- `SE_TRANSIENT_FIELD_NOT_RESTORED` (`CSVRecord.parser`): **potvrđeno izvršavanjem**
  (`provere/SerijalizacijaZapisa.java`). Posle deserijalizacije `get("kolona")` baca
  `IllegalStateException`, a `toMap()` tiho vraća praznu mapu;
- `EI_EXPOSE_REP` za `CSVRecord.values()`: **potvrđeno izvršavanjem** (`provere/IzlaganjeVrednosti.java`):
  izmena vraćenog niza menja sam zapis. Javadoc to navodi („This is not a copy“);
- 3× `PZLA_PREFER_ZERO_LENGTH_ARRAYS`: namerno, jer `null` i `[]` imaju različito značenje za zaglavlje;
- `SF_SWITCH_FALLTHROUGH` u `printComment`: namerno, uz komentar u kodu.

Filter projekta pokriva tačno 5 od 9 nalaza. Ostala 4 se ne vide jer su ispod podrazumevanog praga.

## 6. Planirano

- **Integracioni testovi:** čitanje stvarnih fajlova iz više izvora (fajl, `Reader`, URL,
  `InputStream` sa BOM-om) i saradnja `CSVParser` ↔ `CSVPrinter` preko fajl sistema.
- **PIT (mutaciono testiranje):** procena kvaliteta postojećih i naših testova (koliko mutanata
  „preživi“), sa fokusom na `Lexer` i `CSVFormat`.

## 7. Zaključak

Commons CSV je kvalitetna biblioteka sa izuzetno visokom pokrivenošću i bez ozbiljnih grešaka.
Kombinacija alata ipak je otkrila stvari koje pojedinačne tehnike ne vide:

| Nalaz | Alat | Vrsta |
|---|---|---|
| `InputStream` (Base64 + CRLF) prelama zapis bez navodnika | jedinični testovi + JaCoCo | ponašanje / moguća greška |
| zapis `[""]` se gubi bez navodnika | Jazzer | tihi gubitak podataka |
| lock po vrednosti u `CSVPrinter`-u (~1.5×) | JFR + A/B merenje | performanse |
| `CSVRecord` posle deserijalizacije gubi parser | SpotBugs + provera izvršavanjem | dokumentovano ograničenje |
| `values()` izlaže unutrašnji niz | SpotBugs + provera izvršavanjem | namerni izbor (performanse) |

Pokrivenost od 98.53% grana ne znači odsustvo grešaka. Pokrivenost kaže koji kod je
izvršen, a ne da li je neko proverio da je rezultat tačan. Zato su ovde dodati fuzzing sa
round-trip svojstvom, a u nastavku i mutaciono testiranje (PIT), koje meri upravo to.
