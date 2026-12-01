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
| `prvi_minut.sh` | iz prakse | snimak stanja sistema u prvom minutu incidenta (uptime, dmesg, vmstat, mpstat, pidstat, iostat, free, ps) u jedan fajl |

Pokretanje dok radi neki lab program:

```bash
./prvi_minut.sh dijagnoza.txt
```
