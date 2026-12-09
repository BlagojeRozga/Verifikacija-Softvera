# Lekcija 09 – Simboličko izvršavanje (KLEE)

KLEE izvršava LLVM bitkod sa **simboličkim** ulazima. Na svakom `if` stanje se deli
na dve grane, a uslov grane se dodaje u **uslov putanje** (path condition). Na kraju
putanje SMT rešavač (STP) pronalazi konkretan ulaz koji je zadovoljava. Rezultat je
po jedan test (`.ktest`) za svaku putanju i `.err` fajl za svaku grešku
(ptr, div, assert, free, abort...).

## Pokretanje (Docker, isto kao u materijalu)

```bash
docker pull klee/klee:3.0
cd vezbe/09_klee
docker run --rm --ulimit='stack=-1:-1' -v $PWD:/home/klee/vs klee/klee:3.0 bash vs/pokreni_primere.sh
docker run --rm --ulimit='stack=-1:-1' -v $PWD:/home/klee/vs klee/klee:3.0 bash vs/05_heuristics/poredi_strategije.sh
```

Interaktivno (kao `run-klee-container`): `./run-klee-container`, pa unutra `cd vs/01_intro`,
`clang -emit-llvm -c -g -O0 -Xclang -disable-O0-optnone even_sym.c && klee even_sym.bc`.

## Izmereno (klee/klee:3.0)

| Primer | Putanja / testova | Nalaz |
|---|---|---|
| 01 even | 2 / 2 | nema greške → `klee_assert(0)` je zaista nedostižan |
| 02 bad_even | 3 testa | ASSERTION FAIL za **x = -2147483647** (neparan negativan: `x % 2 == -1`) |
| 03 pointer | 8 putanja, 5 testova (8 sa `--emit-all-errors`) | 4 putanje izlaze van niza od 17 bajtova (pomeraji 17, 17, 17, 18) |
| 04 password | 102 testa, 0,7 s | lozinka **`Pandi_panda`** bez rešavanja jednačina ručno |
| 06 csv_polja | 2073 testa, 0,14 s | **`,,,,`** → upis van niza `pocetak[4]` (linija 25) |
| 06 csv_polja_ispravno | 2264 putanje, 0 grešaka | za SVE 8-bajtne ulaze (2^64) nema greške |

Strategije obilaska (`poredi_strategije.sh`, `-exit-on-error`, limit 60 s):

| Fajl | dfs | random-path | dfs + `-optimize` |
|---|---|---|---|
| ex010-1 (greška na "prvoj" putanji) | 1 test | 850 testova | 2 |
| ex010-2 (greška na "poslednjoj") | 1024 testa | 29 testova | 2 |
| ex015-2 | 32 768 testova, 3,7 s | 30 735, 8,1 s | 2, 0,1 s |
| ex020-2 | **ne nađe za 60 s** | **ne nađe** | 2, 0,2 s |

`-optimize` pretvara `if (a>0) a=1; else a=-1;` u `select` instrukciju (bez grananja),
pa umesto 2^N putanja ostaju 2. To je **spajanje putanja (state merging)** iz pitanja 76.
