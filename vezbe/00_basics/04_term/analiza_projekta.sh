#!/usr/bin/env bash
# Brzi "rendgen" Java projekta samo alatima iz terminala.
# Upotreba: ./analiza_projekta.sh PUTANJA_DO_PROJEKTA
set -euo pipefail
p=${1:?navedi putanju do projekta}
cd "$p"

echo "Projekat: $(pwd)"
echo "Commit:   $(git rev-parse HEAD 2>/dev/null || echo 'nije git')"

echo; echo "== Broj Java fajlova (main / test)"
find src/main -name '*.java' | wc -l
find src/test -name '*.java' | wc -l

echo; echo "== Linija koda (main / test)"
find src/main -name '*.java' -print0 | xargs -0 cat | wc -l
find src/test -name '*.java' -print0 | xargs -0 cat | wc -l

echo; echo "== 5 najvecih klasa"
find src/main -name '*.java' -print0 | xargs -0 wc -l | sort -rn | sed -n '2,6p'

echo; echo "== Broj testova (@Test)"
grep -rh '@Test' src/test | wc -l

echo; echo "== Test klase sa najvise testova"
grep -rc '@Test' src/test --include='*.java' | sort -t: -k2 -rn | head -5

echo; echo "== TODO / FIXME u produkcionom kodu"
grep -rnE 'TODO|FIXME' src/main || echo "(nema)"
