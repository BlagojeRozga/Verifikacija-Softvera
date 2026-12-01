# Lekcija 2: Linux fajl sistem i `/proc`

Primeri uz `00_basics/00_linux` iz VS-materials.

| Fajl | Nivo | Šta pokazuje |
|---|---|---|
| `curenje.c` | srednji | curenje memorije i fajl deskriptora, vidljivo kroz `/proc/PID/status` i `/proc/PID/fd` |
| `server.c` | iz prakse | servis koji ne zatvara fajlove i pada sa `Too many open files` |
| `fd_watch.sh` | iz prakse | monitoring broja otvorenih deskriptora u odnosu na limit iz `/proc/PID/limits` |

## Pokretanje (Linux ili WSL)

Srednji primer:

```bash
gcc -Wall curenje.c -o curenje
./curenje &
PID=$!
for t in 1 2 3 4 5; do
  printf 't=%ss %s fd=%s\n' $t "$(grep VmRSS /proc/$PID/status)" $(ls /proc/$PID/fd | wc -l)
  sleep 2
done
```

Primer iz prakse:

```bash
gcc -Wall server.c -o server
( ulimit -n 64; exec ./server ) &
./fd_watch.sh $! 80
```
