# Lekcija 08 – eBPF (bpftrace)

eBPF = mali program koji se **učitava u kernel** i izvršava kada se desi događaj
(sistemski poziv, funkcija kernela, funkcija u korisničkom programu, tajmer).
Pre učitavanja ga proverava **verifier**: nema neograničenih petlji, nema nevažećih
pristupa memoriji, samo dozvoljene helper funkcije. Rezultati se skupljaju u **mapama**
(brojači, histogrami) u kernelu, a korisnički alat ih ispiše na kraju.

| Sonda | Gde se kači | Stabilnost |
|---|---|---|
| `tracepoint:` | unapred definisane tačke u kernelu | stabilno (ABI) |
| `kprobe:` | bilo koja funkcija kernela | menja se između verzija kernela |
| `uprobe:` | funkcija u korisničkom programu/biblioteci | zavisi od putanje i simbola |
| `profile:hz:N` | tajmer N puta u sekundi (uzorkovanje) | stabilno |

## Komande (WSL / Ubuntu)

```bash
sudo apt install -y bpftrace
bpftrace --version
sudo bpftrace -l 'tracepoint:syscalls:sys_enter_open*'
```

1) Histogram veličina `malloc` poziva (uprobe):

```bash
gcc -g -O0 -o malloc_demo.out malloc_demo.c
sudo bpftrace -e 'uprobe:/lib/x86_64-linux-gnu/libc.so.6:malloc /comm == "malloc_demo.out"/ { @velicina = hist(arg0); @poziva = count(); }' -c ./malloc_demo.out
```

Očekivano: `@poziva: 1000` i histogram koji se udvostručava po redovima
(16, 32, 64, ... 488 u [8K,16K)), jer program traži `i*16` bajtova za i = 0..999.

2) CPU profil (uzorkovanje, kao perf):

```bash
g++ -O2 -g -fno-omit-frame-pointer -no-pie -o prime_np.out ../06_prof_instr/prime.cpp
sudo bpftrace -e 'profile:hz:999 /comm == "prime_np.out"/ { @[ustack(2)] = count(); }' -c ./prime_np.out
```

Ako se umesto imena funkcija vide adrese, prevedi ih: `addr2line -f -i -C -e prime_np.out 0x40115d`.

3) Sistemski pozivi po procesu (tracepoint, Ctrl-C za kraj):

```bash
sudo bpftrace -e 'tracepoint:syscalls:sys_enter_openat { @[comm] = count(); }'
```

## Izmereno u kontejneru (bez tracefs-a: tracepoint/kprobe ne rade, uprobe/profile rade)

- uprobe malloc: `@poziva: 1000`, histogram 1,1,2,4,...,256,488 – tačno kako kod kaže.
- profile prime: 87 + 18 + 3 uzorka, sve u `isPrime` (prime.cpp:6–7, petlja sa `%`), inline-ovano u `main`.
- JVM sa Commons CSV opterećenjem (`pid == cpid`, 99 Hz, 10 s):
  `java` (glavna nit) 1012, `C2 CompilerThread` 48, `C1` 7, `GC Thread#*` 4 → JIT ~5%, GC < 0.5%.
