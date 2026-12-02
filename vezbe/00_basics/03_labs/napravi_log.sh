#!/usr/bin/env bash
# Pravi probni access log veb servera: N linija oblika "IP METOD PUTANJA STATUS VREME_MS"
set -euo pipefail
n=${1:-5000}
for ((i = 1; i <= n; i++)); do
    printf '10.0.%d.%d GET /api/stavka/%d %d %d\n' \
        $((RANDOM % 4)) $((RANDOM % 250)) $((RANDOM % 100)) \
        $(( RANDOM % 10 == 0 ? 500 : 200 )) $((RANDOM % 900))
done > access.log
echo "napravljen access.log sa $n linija"
