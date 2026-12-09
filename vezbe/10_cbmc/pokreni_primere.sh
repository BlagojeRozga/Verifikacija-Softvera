#!/usr/bin/env bash
# Pokrece kljucne CBMC/JBMC primere iz lekcije 10 i ispisuje samo bitne linije.
# Potrebno: sudo apt install -y cbmc jbmc   (za JBMC deo i JDK)
cd "$(dirname "$0")"
f() { echo; echo "### cbmc $*"; cbmc "$@" 2>&1 | grep -E 'FAILURE|\*\* [0-9]+ of|VERIFICATION'; }

cd examples
f 01_file1.c --pointer-check
f 01_file1-fixed.c --pointer-check
f 03_binsearch.c --function binsearch --unwind 6 --bounds-check
f 03_binsearch.c --function binsearch --unwind 5 --unwinding-assertions --bounds-check
f 04_lock-example.c --unwind 1
f 04_lock-example.c --unwind 1 --unwinding-assertions
f 04_lock-example.c --unwind 2
echo "--- kontraprimer (lock):"
cbmc 04_lock-example.c --unwind 2 --trace 2>&1 | grep -E '^  (times|got_lock)=' | sed 's/ (.*//'
f 09_abs.c --function abs --signed-overflow-check
cbmc 09_abs.c --function abs --signed-overflow-check --trace 2>&1 | grep -m1 -E '^  x=' | sed 's/ (.*//'
f 09_abs_fixed.c --function abs --signed-overflow-check

cd ../examples_extra
f 10_increment.c
echo "--- kontraprimer (dve niti):"
cbmc 10_increment.c --trace 2>&1 | grep -E '^  (x|t|s)=' | sed 's/ (.*//'
f 10_increment_fixed.c

if command -v jbmc >/dev/null && command -v javac >/dev/null; then
    cd ../jbmc
    javac -g --release 8 -Xlint:-options org/cprover/CProver.java Microwave.java MicrowaveFixed.java
    echo; echo "### jbmc Microwave (Java model rerne)"
    jbmc Microwave --unwind 6 --trace 2>&1 | grep -E '\*\* [0-9]+ of|VERIFICATION|^State .*function Microwave\.(openDoor|closeDoor|turnHeatOn|turnHeatOff)' \
        | sed -E 's/^State [0-9]+ file Microwave.java function Microwave\.([a-zA-Z]+)\(\).*/  poziv: \1()/'
    echo; echo "### jbmc MicrowaveFixed"
    jbmc MicrowaveFixed --unwind 6 2>&1 | grep -E '\*\* [0-9]+ of|VERIFICATION'
fi
