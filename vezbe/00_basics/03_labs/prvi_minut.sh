#!/usr/bin/env bash
# "Prvi minut" dijagnoze: snimak stanja sistema za izvestaj o incidentu.
# Po uzoru na Netflix-ov "Linux Performance Analysis in 60,000 Milliseconds" (Brendan Gregg).
# Upotreba: ./prvi_minut.sh [izlazni_fajl]
set -uo pipefail

izlaz=${1:-dijagnoza_$(date +%Y%m%d_%H%M%S).txt}

korak() {
    # $1 = naslov, ostalo = komanda
    local naslov=$1
    shift
    printf '\n===== %s  (%s)\n' "$naslov" "$*"
    if command -v "$1" >/dev/null 2>&1; then
        "$@" 2>&1
    else
        echo "[alat $1 nije instaliran]"
    fi
}

{
    echo "Dijagnoza: $(hostname), $(date '+%F %T')"
    korak "1. opterecenje"           uptime
    korak "2. poruke kernela"        sh -c 'dmesg -T 2>/dev/null | tail -n 10 || echo "[dmesg trazi sudo]"'
    korak "3. sistem u vremenu"      vmstat 1 5
    korak "4. CPU po jezgru"         mpstat -P ALL 1 1
    korak "5. procesi u vremenu"     pidstat 1 1
    korak "6. diskovi"               iostat -xz 1 2
    korak "7. memorija"              free -m
    korak "8. top procesi po CPU"    sh -c 'ps -eo pid,ppid,stat,%cpu,%mem,etime,cmd --sort=-%cpu | head -n 6'
} | tee "$izlaz"

echo
echo "Sacuvano u: $izlaz"
