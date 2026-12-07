#!/usr/bin/env bash
# SPORA verzija: za svaku liniju pokrece nove procese (echo | cut, echo | cut).
# Ovako se cesto pisu skripte "na brzinu" - i ovako izgleda lab004 u praksi.
set -euo pipefail
greske=0
while read -r linija; do
    status=$(echo "$linija" | cut -d' ' -f4)
    if [ "$status" = "500" ]; then
        greske=$((greske + 1))
    fi
done < access.log
echo "broj gresaka (500): $greske"
