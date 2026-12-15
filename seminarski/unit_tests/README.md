# Jedinični testovi: Apache Commons CSV

Skripta `run_tests.sh` pokreće postojeće JUnit 5 testove projekta
Apache Commons CSV (commit `e14ef86d34211f9d1b9b6040c5f6dbafc93ba907`)
i čuva rezultate u folderu `rezultati/`.

## Pokretanje

    ./run_tests.sh          # koristi submodul ../commons-csv
    ./run_coverage.sh       # JaCoCo: pre i posle nasih testova

## Šta skripta radi

1. Proverava da su instalirani `java` i `mvn`.
2. Proverava da je projekat na zadatom commit-u.
3. Pokreće `mvn -B test` i izlaz čuva u `rezultati/mvn_test.log` (preko `tee`).
4. Kopira surefire izveštaje (jedan po test klasi) u `rezultati/surefire-reports/`.
5. Upisuje kratak sažetak u `rezultati/sazetak.txt`.

## Rezultat (7. 12. 2026)

    Tests run: 923, Failures: 0, Errors: 0, Skipped: 11
    BUILD SUCCESS, ~10 s (bez prvog preuzimanja zavisnosti)

U kodu postoji 497 anotacija `@Test`, a pokreće se 923 testa, jer
parametrizovani testovi (`@ParameterizedTest`) daju više pokretanja
po jednoj metodi (npr. `CSVDuplicateHeaderTest` daje 348 pokretanja).
