# Lekcija 02: Refaktorisanje radi testabilnosti (beleške)

**Refaktorisanje** = promena unutrašnje strukture koda bez promene ponašanja.
Cilj na kursu: kod koji se ne može testirati prepraviti tako da može.

## Šta kod čini netestabilnim (skrivene zavisnosti)
| Zavisnost | Primer | Rešenje |
|---|---|---|
| vreme | `LocalTime.now()` | proslediti `Clock`; u testu `Clock.fixed(...)` |
| slučajnost | `new Random()` | proslediti konfiguraciju / `new Random(42)` |
| konzola | `cin`, `cout`, `System.out` | proslediti `istream`/`ostream`, `PrintStream` |
| mreža | `HttpClient` unutar klase | interfejs (`IWeatherHttpService`) + test implementacija |
| fajlovi | `File.ReadAllText("key.txt")` | ključ/čitač kroz konstruktor |
| sve u `main` | kalkulator | izdvojiti funkcije po jednu odgovornost |

## Tehnike
1. **Izdvoji metodu / čistu logiku** (ulaz -> izlaz).
2. **Inverzija zavisnosti**: klasa zavisi od interfejsa, ne od konkretne klase.
3. **Ubrizgavanje zavisnosti** (dependency injection) kroz konstruktor ili parametar.
4. **Zamena implementacije** u testu (lažni sat, bafer, test HTTP servis -> kasnije mock).
5. Testovi ne diraju **interno stanje** klase, samo javni interfejs.

## Tri primera iz materijala
- **C++ kalkulator** (`kalkulator/`): `main` radi sve preko `cin/cout`. Posle: `showChoices(ostream&)`,
  `readChoice(istream&, int*)`, `readOperands`, `calculate` (baca `invalid_argument`), `printResults(ostream&, ...)`.
  Test: `istringstream`/`ostringstream` umesto tastature/ekrana; `g++ calculator.cpp test.cpp -o test && ./test`.
- **Java Game of Life**: `RandomConfiguration` -> nedeterministično. Dodata `ManualConfiguration`
  (od nje nasleđuje `GliderConfiguration`) za zadatu tablu; ispis izvučen u interfejs `View`
  (`ConsoleView`, `PrintStreamView`) iz klase `GameOfLife`.
- **C# vremenska prognoza**: `WeatherService` sam pravi `HttpClient` i čita `key.txt`.
  Posle: `IWeatherService` / `OpenWeatherService`, HTTP izdvojen u `IWeatherHttpService`
  (`WeatherHttpService` za produkciju, `TestWeatherHttpService` vraća zadati JSON).
- **Moj primer** (`Pre.java` / `Posle.java`): pozdrav po satu, `Clock` + `PrintWriter` spolja.

## Commons CSV (seminarski)
`Lexer(CSVFormat, ExtendedBufferedReader)`, `CSVParser(Reader, ...)`, `CSVPrinter(Appendable, ...)` ->
testovi koriste `StringReader`/`StringBuilder`, bez fajlova. Kod u submodulu se ne menja.

## Ispit / odbrana / praksa
- Ispit: Q1 pitanje 3 (održivost), Q2 grupa (testiranje u razvoju, pitanje 10).
- Odbrana: novi testovi u svom folderu, isti obrazac (`StringReader`).
- Praksa: Spring/Guice/.NET DI, mock objekti (lekcija 04), refaktorisanje samo uz zelene testove.
