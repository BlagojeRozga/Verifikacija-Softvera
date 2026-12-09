#!/usr/bin/env bash
# Lekcija 12: verifikacija svih Dafny primera.
# Instalacija: sudo apt install -y dotnet-sdk-8.0 z3 && dotnet tool install --global dafny
#              (i dodati ~/.dotnet/tools u PATH)
cd "$(dirname "$0")"
export PATH="$PATH:$HOME/.dotnet/tools"
command -v dafny >/dev/null || { echo "dafny nije instaliran"; exit 1; }
# Ako dafny ne nadje svoj Z3, koristi sistemski (apt install z3)
SOLVER=()
command -v z3 >/dev/null && SOLVER=(--solver-path "$(command -v z3)")

for f in 01_factorial/factorial.dfy 02_fib/fib_faulty.dfy 02_fib/fib_correct.dfy \
         03_maximum/maximum.dfy 04_lsearch/lsearch.dfy 05_bsearch/bsearch.dfy \
         06_csv/split_join.dfy \
         07_mutacije/factorial_bez_requires.dfy 07_mutacije/bsearch_low_mid.dfy \
         07_mutacije/split_join_bez_indukcije.dfy; do
    echo "### $f"
    dafny verify --allow-deprecation "${SOLVER[@]}" "$f" 2>&1 | grep -E 'Error|finished'
done
