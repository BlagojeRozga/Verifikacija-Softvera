#!/usr/bin/env bash
# Upotreba: fd_watch.sh PID [prag_u_procentima]
# Prati broj otvorenih fajl deskriptora procesa i upozorava kad se priblizi limitu.
set -euo pipefail
pid=$1
prag=${2:-80}
limit=$(awk '/^Max open files/ {print $4}' "/proc/$pid/limits")
while [ -d "/proc/$pid" ]; do
    otvoreno=$(ls "/proc/$pid/fd" 2>/dev/null | wc -l)
    procenat=$(( otvoreno * 100 / limit ))
    status=OK
    [ "$procenat" -ge "$prag" ] && status=UPOZORENJE
    printf '%s pid=%s fd=%s/%s (%s%%) %s\n' "$(date +%T)" "$pid" "$otvoreno" "$limit" "$procenat" "$status"
    sleep 1
done
echo "proces $pid je zavrsen"
