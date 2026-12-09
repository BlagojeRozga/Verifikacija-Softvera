# Lekcija 07 – Profajliranje uzorkovanjem (perf, async-profiler, JFR)

Uzorkovanje (sampling): profajler N puta u sekundi zaustavi program i zapiše **stek**.
Metoda koja se pojavi u 30% uzoraka troši ~30% vremena. Program se **ne menja**,
a usporenje je malo (~1–5%). Cena je to što je rezultat **statistički**: malo uzoraka znači veliku grešku.

| | Instrumentacija (lekcija 06: Callgrind) | Uzorkovanje (lekcija 07: perf, JFR) |
|---|---|---|
| Kako | ubacuje kod / emulira svaku instrukciju | periodično "slika" stek |
| Usporenje | 10–50× | ~1–5% |
| Rezultat | tačan broj (deterministički) | procena (varira od pokretanja do pokretanja) |
| Produkcija | ne | da |

## 1. perf (C/C++)

U WSL-u: `sudo apt install -y linux-tools-generic`, pa se perf poziva punom putanjom
(`/usr/lib/linux-tools-*/perf`). Hardverski brojači (`cycles`, `cache-misses`) su u
WSL-u i VM-ovima najčešće `<not supported>`. Softverski događaji (`task-clock`,
`page-faults`) i uzorkovanje sa `-F` rade.

```bash
P=$(ls /usr/lib/linux-tools-*/perf | head -1)
g++ -O3 -g -fno-omit-frame-pointer -fno-inline -o call_graph.out call_graph.cpp
sudo $P record -F 4999 -g ./call_graph.out
sudo $P report --stdio --no-children     # "self" vreme
sudo $P report --stdio --children        # self + sve što je pozvano (inclusive)
g++ -O3 -g -o cm.out cache_misses.cpp
sudo $P stat -r 5 -e task-clock,page-faults ./cm.out        # vector
sudo $P stat -r 5 -e task-clock,page-faults ./cm.out list   # list
```

Izmereno (kontejner): vector 1.72 ms / 357 page-faults, list 4.29 ms / 912 page-faults.
call_graph traje samo nekoliko ms, pa ima ~12 uzoraka (33.33% = 4/12). To je primer
premalog broja uzoraka.

## 2. Java: JFR (ugrađen u JDK) i async-profiler

`ProfilerTarget` ima 4 niti: `cpu-worker` (isPrime), `allocation-worker` (byte[4096]),
i dve `lock-worker` niti koje se bore za isti `synchronized (LOCK)`.

```bash
javac ProfilerTarget.java
java -XX:StartFlightRecording=filename=rec.jfr,settings=profile ProfilerTarget 15
jfr summary rec.jfr
jfr print --events jdk.ExecutionSample --stack-depth 1 rec.jfr | grep -A1 'stackTrace = \[' | grep -v -E 'stackTrace|^--' | sed 's/line:.*//;s/^ *//' | sort | uniq -c | sort -rn | head
```

Izmereno (15 s): lockWorker 1381, allocationWorker 1268, isPrime 1161, cpuWorker 264 uzoraka;
ObjectAllocationSample: byte[] 4351; JavaMonitorEnter: 80 (nadmetanje za LOCK).

async-profiler (https://github.com/async-profiler/async-profiler/releases, verzija 4.1):

```bash
java -agentpath:$HOME/async-profiler-4.1-linux-x64/lib/libasyncProfiler.so=start,event=itimer,file=flame.html ProfilerTarget 10
```

Rezultat (agregirano po vrhu steka): lockWorker 33.6%, allocationWorker 29.7%,
isPrime 25.0%, cpuWorker 8.3%. Isti redosled kao JFR: **dva nezavisna alata se slažu**.
`flame.html` se otvara u pregledaču (u WSL-u: `explorer.exe flame.html`).
