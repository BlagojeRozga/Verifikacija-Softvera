# Jazzer – fuzz testiranje Apache Commons CSV (commit e14ef86)

**Jazzer** je fuzzer za JVM, zasnovan na libFuzzer-u. Usmerava ga pokrivenost koda:
instrumentiše bajtkod, prati koje grane je ulaz pokrio, i čuva i menja (mutira) ulaze
koji otkrivaju nove grane. Fuzz test se piše kao JUnit 5 metoda sa anotacijom `@FuzzTest`.
Jazzer sam pravi argumente (`String`, `List<String>`, `int`, `boolean` ...) i poziva metodu
stotine hiljada puta.

Kod biblioteke se ne menja. Testovi su u `src/test/java/org/apache/commons/csv/CsvFuzzTest.java`
i koriste samo javni API.

## Svojstva koja se proveravaju

| Fuzz test | Svojstvo |
|---|---|
| `parserNePucaNaProizvoljnomUlazu` | proizvoljan tekst se parsira bez neočekivanog izuzetka; dozvoljen je samo dokumentovani `UncheckedIOException` za neispravan CSV |
| `zapisPaCitanjeDajeIsto` | *round-trip*: lista vrednosti → `CSVPrinter` (DEFAULT) → `CSVParser` → **ista** lista |
| `zapisPaCitanjeSaProizvoljnimFormatom` | isti round-trip, ali fuzzer bira i format: delimiter (i višeznakovni), da li postoje navodnici i escape znak |

## Pokretanje

```bash
./run_jazzer.sh ../commons-csv 60
```

Skripta proverava commit, izgradi Commons CSV iz submodula i instalira ga u `~/.m2`.
Zatim pokrene fuzz testove u regresionom režimu, kao obične JUnit testove. Na kraju
svaki test fuzzuje zadati broj sekundi (`JAZZER_FUZZ=1`). Sažetak ide u `rezultati/sazetak.txt`,
a pronađeni ulazi (`crash-*`) u `rezultati/nalazi/`.

## NALAZ 1: zapis `[""]` se gubi kada format nema navodnike

Fuzzer je u trećem testu brzo našao ulaz koji ruši round-trip:

```
format: delimiter=',' quote=null escape='\'   vrednosti: [""]
CSV tekst: "\r\n"   ->   pročitano: []   (očekivano: [[""]])
```

Bez navodnika `CSVPrinter` zapis sa jednom praznom vrednošću upisuje kao **prazan red**.
Parser prazne redove preskače (`ignoreEmptyLines=true` u DEFAULT formatu), pa zapis
**nestaje**. Sa navodnicima se upisuje `""` i sve radi. Ovo nije pad programa, već tihi
gubitak podataka u retkom formatu. Taj slučaj se u testu preskače, da bi fuzzer mogao da
traži druge greške.

Ostatak fuzzovanja (60 s po testu, ~1.8–2.3 miliona izvršenja po testu) nije dao nove nalaze. Vidi `rezultati/sazetak.txt`.
