# Lekcija 10 – Ograničena provera modela (CBMC, JBMC)

CBMC prevodi C program u formulu: petlje se **odmotaju k puta**, sve putanje odjednom
postaju jedna SAT/SMT formula `program ∧ ¬svojstvo`. Ako je formula zadovoljiva, model
je **kontraprimer** (`--trace`). Ako nije, svojstvo važi **za sve ulaze, do dubine k**.
Bez `--unwinding-assertions` CBMC ne proverava da li je k dovoljno, pa rezultat
"SUCCESSFUL" može biti lažan.

```bash
sudo apt install -y cbmc jbmc
./pokreni_primere.sh
```

## Izmereno (cbmc/jbmc 5.95.1)

| Primer | Komanda | Rezultat |
|---|---|---|
| 01 argv[2] | `--pointer-check` | FAILURE: pointer outside object bounds (argc može biti 1) |
| 01 fixed | `--pointer-check` | SUCCESSFUL |
| 03 binsearch | `--unwind 6` | SUCCESSFUL; sa `--unwind 5 --unwinding-assertions`: loop 0 FAILURE (5 nije dovoljno) |
| 04 lock | `--unwind 1` | **SUCCESSFUL (lažno!)** |
| 04 lock | `--unwind 1 --unwinding-assertions` | FAILURE unwinding assertion → k nije dovoljno |
| 04 lock | `--unwind 2` | FAILURE `assertion LOCK`: got_lock 0 → 4294967295 (unsigned--), pa unlock bez lock |
| 09 abs | `--signed-overflow-check` | FAILURE za x = -2147483648 (`-INT_MIN` ne staje u int) |
| 10 increment (2 niti) | — | FAILURE: obe niti pročitaju x=0, obe upišu 1 (data race) |
| 10 increment fixed (mutex) | — | SUCCESSFUL |
| JBMC Microwave | `--unwind 6` | FAILURE: `turnHeatOn()` pa `openDoor()` → vrata otvorena, grejač radi |
| JBMC MicrowaveFixed | `--unwind 6` | SUCCESSFUL (0 od 33) |

`jbmc/org/cprover/CProver.java` je mali stub: JBMC prepoznaje `CProver.nondetInt()` i
`CProver.assume(...)` po imenu i tretira ih kao nedeterminističku vrednost i pretpostavku.
