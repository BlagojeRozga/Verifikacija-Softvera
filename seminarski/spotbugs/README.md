# SpotBugs – statička analiza Apache Commons CSV (commit e14ef86)

**SpotBugs** (naslednik FindBugs-a) analizira **Java bajtkod** (`.class`), a ne izvorni kod,
i traži **obrasce grešaka** (bug patterns): ~400 detektora za null dereferenciranje, loše
`equals`/`hashCode`, izlaganje unutrašnjeg stanja, probleme serijalizacije, nebezbedan
višenitni kod... Program se ne pokreće, pa nalaz znači da je **obrazac prepoznat**, a ne
da je greška potvrđena. Zato se svaki nalaz **trijažira**.

## Pokretanje

```bash
./run_spotbugs.sh                # koristi submodul ../commons-csv
```

Skripta pokreće dve analize i dve provere izvršavanjem. Rezultati su u `rezultati/`:
`sazetak.txt`, `nalazi.txt`, `spotbugs.html` (otvoriti u pregledaču) i `spotbugs.xml`.
Kod projekta se ne menja.

| | A) Kao održavaoci | B) Pun režim |
|---|---|---|
| Kako | `mvn compile spotbugs:check` (plugin 4.9.3.0) | SpotBugs 4.9.3 samostalno (`FindBugs2`) |
| Effort / prag | podrazumevano / medium | **max / low** |
| Filter | `src/site/resources/spotbugs/spotbugs-exclude-filter.xml` | **bez filtera** |
| Nalaza | **0** | **9** |

Rezultat A je očekivan, jer projekat pokreće `spotbugs:check` u podrazumevanom build-u
(`defaultGoal`), pa nijedan nalaz ne sme da prođe. B pokazuje šta je sakriveno filterom
i šta se vidi tek na niskom pragu.

## Trijaža svih 9 nalaza

| # | Obrazac | Mesto | U filteru? | Ocena | Obrazloženje |
|---|---|---|---|---|---|
| 1 | EI_EXPOSE_REP | `CSVRecord.values()` | da | **tačan, namerno** | vraća unutrašnji niz; izmena menja zapis (**potvrđeno**, vidi dole). Javadoc: "This is **not** a copy." Izbor zbog performansi. |
| 2 | EI_EXPOSE_REP | `CSVRecord.getParser()` | da | namerno | API vraća parser koji je napravio zapis; to je smisao metode |
| 3 | SE_TRANSIENT_FIELD_NOT_RESTORED | `CSVRecord.parser` | **ne** (prag low) | **tačan, dokumentovan** | posle deserijalizacije `parser == null` → pristup po imenu kolone ne radi (**potvrđeno**) |
| 4 | EI_EXPOSE_REP | `CSVFormat$Predefined.getFormat()` | da | **lažno pozitivan** | `CSVFormat` je nepromenljiv (immutable), pa deljenje reference ne može da naruši stanje |
| 5 | PZLA_PREFER_ZERO_LENGTH_ARRAYS | `CSVFormat.toStringArray` | ne (low) | namerno | interna metoda, `null` se prenosi dalje |
| 6 | PZLA_PREFER_ZERO_LENGTH_ARRAYS | `CSVFormat.getHeader()` | ne (low) | namerno | `null` = "zaglavlje nije zadato", a `[]` = "zaglavlje se čita iz prve linije". Prazan niz bi izgubio tu razliku |
| 7 | PZLA_PREFER_ZERO_LENGTH_ARRAYS | `CSVFormat.getHeaderComments()` | ne (low) | namerno | isto: `null` znači da nije zadato |
| 8 | SF_SWITCH_FALLTHROUGH | `CSVPrinter.printComment` | da | namerno | `CR` pa `LF` treba da odrade isto; u kodu stoji komentar `// falls-through: break intentionally excluded.` |
| 9 | EI_EXPOSE_REP | `CSVParser.iterator()` | da | namerno | parser je jednoprolazni: svi iteratori dele isti tok zapisa |

**Rezime:** 0 grešaka koje traže izmenu koda, 2 potvrđena ponašanja koja korisnik
biblioteke mora da zna (#1, #3), 1 lažno pozitivan nalaz (#4) i 6 namernih dizajnerskih
odluka. Filter projekta pokriva tačno 5 nalaza (#1, 2, 4, 8, 9). Preostala 4 su prioriteta
*low* i vide se samo uz `-low`.

## Provere izvršavanjem (`provere/`)

```
--- SE_TRANSIENT_FIELD_NOT_RESTORED (CSVRecord.parser)
PRE   get("grad") = Beograd, toMap() = {ime=Ana, grad=Beograd}, getParser() = postoji
POSLE get(1)      = Beograd, toMap() = {}, getParser() = null, isMapped("grad") = false
POSLE get("grad") -> IllegalStateException: No header mapping was specified, ...
--- EI_EXPOSE_REP (CSVRecord.values())
PRE   zapis = [a, b, c]
POSLE zapis = [IZMENJENO, b, c]  (get(0) = IZMENJENO)
```

Zapažanje uz #3: posle deserijalizacije `get("grad")` baca izuzetak (glasno), ali `toMap()`
**tiho vraća praznu mapu**, iako je zapis imao zaglavlje. Javadoc za `getParser()` upozorava
da parser nije serijalizovan, ali `toMap()` kaže samo "the map is empty if the record has no headers".
Ovo je vredno pomenuti u izveštaju kao **rizik za korisnika API-ja**, ne kao bag.

## Statička i dinamička analiza (za odbranu)

- SpotBugs: brz, bez pokretanja, gleda **sve** putanje u bajtkodu, ali zna samo obrasce. Daje lažno pozitivne nalaze (#4) i ne zna nameru (#6, #8).
- Testovi i Jazzer: nalaze samo ono što izvrše, ali je nalaz **siguran**. NALAZ 1 iz Jazzer-a (gubitak zapisa `[""]`) SpotBugs ne vidi: to je semantička greška round-trip-a, a ne obrazac.
- Najjače je kombinovanje: statički nalaz → hipoteza → mali program koji je potvrdi (`provere/`).
