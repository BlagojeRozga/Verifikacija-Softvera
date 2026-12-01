# Čas 3: Dijagnoziranje problema (`00_basics/01_labs`)

Lab programi (`lab001.c` … `lab013.c`) se nalaze u repozitorijumu VS-materials:

```bash
git clone https://github.com/MATF-Software-Verification/VS-materials.git ~/VS-materials
cd ~/VS-materials/00_basics/01_labs
make all
```

Potrebni alati (Ubuntu / WSL):

```bash
sudo apt install -y sysstat htop strace lsof iproute2 tcpdump netcat-openbsd
```

## Fajlovi u ovom folderu

| Fajl | Nivo | Šta radi |
|---|---|---|
| `aplikacija.c` | iz prakse (deo 3.2) | program koji ne kaže zašto ne radi; `strace -e trace=openat ./aplikacija` otkriva da ne nalazi konfiguraciju |
| `prvi_minut.sh` | iz prakse (deo 3.1) | snimak stanja sistema u prvom minutu incidenta (uptime, dmesg, vmstat, mpstat, pidstat, iostat, free, ps) u jedan fajl |

Pokretanje dok radi neki lab program:

```bash
./prvi_minut.sh dijagnoza.txt
```
