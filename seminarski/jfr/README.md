# JFR – profajliranje Apache Commons CSV (commit e14ef86)

**Java Flight Recorder (JFR)** je profajler ugrađen u JVM, a radi uzorkovanjem.
Na svakih ~10–20 ms (podešavanje `profile`) zapiše stek svake niti koja radi
(`jdk.ExecutionSample`). Zapisuje i uzorke alokacija (`jdk.ObjectAllocationSample`),
GC pauze i čekanje na lock-ove. Režijski trošak je ~1–2%, pa se koristi i u produkciji.

## Šta se meri

Kod biblioteke se ne menja. Opterećenje (`CsvWorkload`) koristi samo javni API.
Ulaz je `CSV-198/optd_por_public.csv` iz test resursa projekta (8.5 MB, 18 761 zapis,
44 kolone, separator `^`). Fajl se jednom učita u memoriju, da disk ne bi bio u profilu.
Zatim se u krug izvršavaju tri faze:

| Faza | Šta radi | API |
|---|---|---|
| PARSIRANJE | čita sve kolone po indeksu | `CSVParser`, `CSVRecord.get(int)` |
| ZAGLAVLJE | pristup kolonama po imenu | `setHeader()`, `CSVRecord.get(String)` |
| ISPIS | parsira i ponovo ispisuje sve zapise | `CSVPrinter.printRecord` |

## Pokretanje

```bash
./run_jfr.sh ../commons-csv 30   # iz foldera jfr/; prvi argument je putanja do submodula
```

Skripta proveri commit, izgradi i instalira Commons CSV, izgradi opterecenje i snimi
`rezultati/csv.jfr`. Zatim iz snimka izvuče CPU, alokacije, GC i lock-ove u
`rezultati/sazetak.txt` i pokrene A/B proveru (`PrinterAB`).
Snimak se može otvoriti i grafički u **JDK Mission Control** (Method Profiling, Memory, Lock Instances).

## Rezultati (30 s, OpenJDK 21, kontejner)

Propusnost: PARSIRANJE ~375 000 zapisa/s, ZAGLAVLJE ~368 000, ISPIS ~180 000 (parsiranje + ispis).

Najtoplija mesta (prva metoda Commons CSV na steku, ~2 700 uzoraka):

| Udeo | Mesto | Šta je to |
|---|---|---|
| 37–56% | `Lexer.parseSimpleToken` l. 430/432 | `token.content.append((char) cur)` i `reader.read()` – znak po znak |
| 12–17% | `CSVParser.addRecordValue` l. 569/573 | l. 569 `content.toString()` (novi String za svaku vrednost), l. 573 `recordList.add` (rast liste → `Arrays.copyOf`) |
| ~8–9% | `CSVPrinter.print(Object)` l. 203/207 | `lock.lock()` / `lock.unlock()` – **ReentrantLock za svaku vrednost** |
| ~9–12% | `CSVFormat.print` / `printWithQuotes` | sam ispis i odluka o navodnicima |

Napomena: procenti se razlikuju između pokretanja (npr. linija 432: 14% pa 31%), jer
JIT različito inline-uje kod i jer je ovo statistika. Zato se gleda **red veličine i redosled**, ne decimale.

**Alokacije:** ~28 GB za 30 s (byte[] 42%, String 28%, char[] 13%). Svaka vrednost postaje novi String.
**GC:** 157 sakupljanja, ukupno ~155 ms pauze, što je 0.5% vremena. GC **nije** usko grlo.
**Lock-ovi:** `jdk.ThreadPark` = 0 i `jdk.JavaMonitorEnter` = 0. Nema nadmetanja, ali uzimanje lock-a ipak košta CPU.

## Hipoteza iz snimka i A/B provera

JFR pokazuje ~9% CPU-a u `ReentrantLock` metodama (`initialTryLock`, `signalNext`), iako
radi samo jedna nit. `CSVPrinter` (od verzije 1.10) uzima lock **za svaku vrednost**, dakle
~44 puta po zapisu, plus jednom za ceo zapis. `CSVFormat.printRecord(Appendable, ...)` daje
isti izlaz sa jednim `synchronized` po zapisu.

```
A  CSVPrinter.printRecord           74 ms
B  CSVFormat.printRecord            49 ms
A/B = 1.53x, izlaz identican: true
```

Zaključak: thread-safety `CSVPrinter`-a ima merljivu cenu u jednonitnom ispisu (~1.5×
na ovom ulazu). U razlici nije samo lock: `CSVPrinter` vodi i brojač zapisa i stanje
`newRecord`, ali lock je najveći pojedinačni deo koji JFR vidi. Ovo je **zapažanje o
performansama, ne greška**. Biblioteka namerno bira bezbednost za više niti.

## Uzorkovanje vs instrumentacija (za odbranu)

- JFR **ne broji** pozive, već procenjuje udeo vremena iz uzoraka. 2 700 uzoraka daje grešku reda ±1–2%.
- Instrumentacija (npr. Callgrind, lekcija 06) daje tačne brojeve, ali 10–50× usporava i menja JIT ponašanje.
- JFR (kao i async-profiler) uzorkuje niti i van safepoint-a, pa nema "safepoint bias" klasičnih
  profajlera. Vidi i inline-ovane metode: `ensureCapacityInternal` je provera kapaciteta unutar
  `StringBuilder.append`, a ne stvarno realociranje bafera.
