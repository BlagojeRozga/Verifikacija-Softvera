# Analiza projekta Apache Commons CSV

Praktični seminarski rad iz predmeta **Verifikacija softvera** (master studije,
Matematički fakultet, Univerzitet u Beogradu, školska 2026/27).

## Autor

- **Blagoje Rozgić**, master studije, Matematički fakultet u Beogradu

## Analizirani projekat

[Apache Commons CSV](https://github.com/apache/commons-csv) je Java biblioteka za čitanje
i pisanje CSV fajlova u raznim varijantama (RFC 4180, Excel, MySQL, PostgreSQL, TDF ...).
Glavne klase su `CSVFormat` (opis formata, nepromenljiv objekat), `CSVParser` + `Lexer`
(čitanje), `CSVRecord` (jedan zapis) i `CSVPrinter` (pisanje).

| | |
|---|---|
| Repozitorijum | https://github.com/apache/commons-csv |
| Grana / oznaka | `master`, oznaka `rel/commons-csv-1.14.1` |
| Commit | [`e14ef86d34211f9d1b9b6040c5f6dbafc93ba907`](https://github.com/apache/commons-csv/tree/e14ef86d34211f9d1b9b6040c5f6dbafc93ba907) |
| U ovom repozitorijumu | git submodul `commons-csv/` |

Kod projekta se **ne menja**. Novi testovi se privremeno kopiraju u projekat samo za
vreme merenja, a skripta ih posle uklanja.

## Korišćeni alati

| # | Alat / tehnika | Folder | Skripta | Status |
|---|---|---|---|---|
| 1 | Jedinični testovi (JUnit 5) + pokrivenost (JaCoCo) | [`unit_tests/`](unit_tests/) | `run_tests.sh`, `run_coverage.sh` | ✅ |
| 2 | Fuzz testiranje (Jazzer) | [`jazzer/`](jazzer/) | `run_jazzer.sh` | ✅ |
| 3 | Profajliranje (Java Flight Recorder + JDK Mission Control) | [`jfr/`](jfr/) | `run_jfr.sh` | ✅ |
| 4 | Statička analiza bajtkoda (SpotBugs) | [`spotbugs/`](spotbugs/) | `run_spotbugs.sh` | ✅ |
| 5 | Integracioni testovi | `integration_tests/` | – | u izradi |
| 6 | Mutaciono testiranje (PIT) | `pit/` | – | u izradi |

Svaki folder ima `README.md` sa opisom, skriptu za reprodukciju i folder `rezultati/`
sa izlazom alata. Detaljna analiza i zaključci su u [`ProjectAnalysisReport.md`](ProjectAnalysisReport.md).

## Reprodukcija rezultata

Potrebno: Linux (testirano na Ubuntu / WSL), **JDK 17+**, **Maven 3.9+**, `git`.

```bash
git clone --recurse-submodules https://github.com/MATF-Software-Verification/2026_Analysis_commons-csv.git
cd 2026_Analysis_commons-csv
```

Ako je repozitorijum već kloniran bez submodula:

```bash
git submodule update --init
```

Svaka skripta prvo proveri da je submodul na commit-u `e14ef86`, pa tek onda radi:

```bash
./unit_tests/run_tests.sh          # 923 postojeća testa projekta (~1 min)
./unit_tests/run_coverage.sh       # JaCoCo: pokrivenost pre i posle naših testova (~2 min)
./jazzer/run_jazzer.sh "$PWD/commons-csv" 60    # 3 fuzz testa po 60 s
./jfr/run_jfr.sh "$PWD/commons-csv" 30          # JFR snimak od 30 s + analiza + A/B merenje
./spotbugs/run_spotbugs.sh         # SpotBugs: konfiguracija projekta i pun režim
```

Prvi argument je putanja do Commons CSV-a. Ako se izostavi, koristi se submodul `commons-csv/`.
Rezultati se upisuju u `<alat>/rezultati/`.

## Zaključci

1. **Postojeći testovi su veoma dobri:** 923 testa prolaze, pokrivenost grana je 97.59%.
   Naši testovi je podižu na **98.53%** (7 novih grana, npr. `readEscape` i štampanje
   `Reader`-a sa višeznakovnim delimiterom).
2. **NALAZ (jedinični testovi):** vrednost tipa `InputStream` se upisuje kao Base64 sa `\r\n`
   na kraju. Bez navodnika taj CRLF prelama zapis na dva reda pri ponovnom čitanju.
3. **NALAZ (Jazzer):** u formatu bez navodnika zapis `[""]` se upisuje kao prazan red, a
   parser ga pri čitanju preskače, pa se **zapis tiho gubi**.
4. **Performanse (JFR):** najviše vremena troši `Lexer.parseSimpleToken`, koji čita znak po
   znak. Alokacije su velike (svaka vrednost je novi `String`), ali GC troši samo ~0.5% vremena.
   `CSVPrinter` uzima `ReentrantLock` za svaku vrednost. A/B merenje pokazuje da je ispis
   preko `CSVFormat.printRecord` ~1.5× brži, uz identičan izlaz.
5. **SpotBugs:** sa konfiguracijom projekta 0 nalaza, u punom režimu 9. Od tih 9, jedan je
   lažno pozitivan, a dva su potvrđena izvršavanjem: `CSVRecord.values()` vraća unutrašnji niz,
   a posle deserijalizacije `CSVRecord` gubi parser, pa pristup koloni po imenu baca izuzetak.
   Oba ponašanja su namerna ili dokumentovana.

## Licenca

Apache Commons CSV je pod licencom Apache 2.0. Skripte i testovi u ovom repozitorijumu su
napisani za potrebe seminarskog rada.
