# Lekcija 03: jedinični testovi i pokrivenost koda

## C++: gcov (kalkulator iz lekcije 02)

    cd ../02_refactoring/kalkulator
    g++ -g -O0 --coverage calculator.cpp test.cpp -o test   # pravi .gcno (mapa koda)
    ./test                                                   # pravi .gcda (brojači izvršavanja)
    gcov -b -c -o test-calculator calculator.cpp             # izveštaj + calculator.cpp.gcov
    grep '#####' calculator.cpp.gcov                         # linije koje NIKAD nisu izvršene

Rezultat: linije 37.50% od 56, grane izvršene 80% od 30, uzete bar jednom 33.33%.
(Sa `lcov` + `genhtml` se pravi HTML izveštaj: `sudo apt install lcov`.)

## Java: JUnit + JaCoCo (Game of Life iz materijala, Gradle)

    cd gol
    mvn test                        # (ili: gradle test jacocoTestReport)
    # Maven: target/surefire-reports/ i target/site/jacoco/index.html
    # testovi:     build/reports/tests/test/index.html
    # pokrivenost: build/jacocoHtml/index.html

Rezultat: 1 test prolazi, ali pokrivenost instrukcija je samo 5% (grane 10%):
test proverava samo `ManualConfiguration` (model.conf 70%).

## Seminarski (Commons CSV): vidi ../../seminarski/unit_tests/
