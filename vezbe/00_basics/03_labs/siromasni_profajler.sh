#!/usr/bin/env bash
# "Siromasni profajler" (poor man's profiler): N puta zaustavi proces debagerom,
# zapamti u kojoj je funkciji, pa prebroji. Funkcija koja se najcesce pojavljuje
# je ona u kojoj program provodi najvise vremena.
# Upotreba: ./siromasni_profajler.sh PID [broj_uzoraka]
set -euo pipefail
pid=$1
uzoraka=${2:-40}
for ((i = 0; i < uzoraka; i++)); do
    gdb -p "$pid" -batch -ex bt 2>/dev/null \
        | grep -E '^#' | awk '{print $4}' | paste -sd'<'
done | sort | uniq -c | sort -rn
