# Čas 4: Efikasno korišćenje terminala (`00_basics/02_term`)

| Fajl | Nivo | Šta radi |
|---|---|---|
| `analiza_projekta.sh` | iz prakse | "rendgen" Java projekta: broj fajlova, linija, najveće klase, broj testova, TODO komentari |

Primer (Commons CSV na commitu iz prijave seminarskog):

```bash
git clone https://github.com/apache/commons-csv.git ~/commons-csv
cd ~/commons-csv && git checkout rel/commons-csv-1.14.1
~/Verifikacija-Softvera/vezbe/00_basics/04_term/analiza_projekta.sh ~/commons-csv
```

Za analizu loga koristi `access.log` iz `../03_labs/napravi_log.sh`.
