# Lekcija 12 – Dafny (verifikacija dokazivanjem)

Dafny je programski jezik u kome se uz kod pišu **specifikacije**: preduslovi (`requires`),
postuslovi (`ensures`), invarijante petlji (`invariant`), mere terminacije (`decreases`) i
leme (`lemma`). Verifikator (Boogie + SMT rešavač Z3) dokazuje da kod zadovoljava
specifikaciju **za sve ulaze**, bez pokretanja programa.

## Instalacija (Ubuntu/WSL)

```bash
sudo apt install -y dotnet-sdk-8.0 z3
dotnet tool install --global dafny
echo 'export PATH="$PATH:$HOME/.dotnet/tools"' >> ~/.bashrc && source ~/.bashrc
dafny --version
./pokreni_primere.sh
```

## Izmereno (Dafny 4.11.0, Z3 4.8.12)

| Fajl | Rezultat | Zašto |
|---|---|---|
| 01 factorial | 1 verified | `requires 0 <= n` garantuje terminaciju, a `ensures 1 <= ...` se dokazuje indukcijom |
| 02 fib_faulty | **invariant could not be proved on entry** | za `n = 0`: `i = 1`, pa `0 < i <= n` ne važi pre petlje |
| 02 fib_correct | 2 verified | `if (n == 0) { return 0; }` pokriva slučaj |
| 03 maximum | 4 verified | invarijante: `max in values`, svi do `idx` ≤ max; lema o jedinstvenosti bez tela |
| 04 lsearch | 2 verified | invarijanta: ključ nije među prvih `index` |
| 05 bsearch | 3 verified | invarijanta: ključ nije van `[low, high)` |
| 06 split_join | **8 verified** | `Join(Split(s)) == s` za SVAKI string, `|Split(s)| == broj separatora + 1` i kontraprimer `[""]` za parser koji preskače prazne linije |
| mutacija: factorial bez `requires` | decreases must be bounded below by 0 | `Factorial(-1)` se nikad ne završava |
| mutacija: bsearch `low := mid` | **cannot prove termination** | za `high = low + 1` je `mid = low`, pa se petlja vrti večno |
| mutacija: split_join bez indukcije | postcondition could not be proved | bez induktivne hipoteze (i uz `{:induction false}`) Z3 ne može sam |
