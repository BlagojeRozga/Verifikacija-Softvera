#!/usr/bin/env bash
#
# sinhronizuj_projekat.sh - prenosi seminarski/ iz ovog repozitorijuma
# (BlagojeRozga/Verifikacija-Softvera) u repozitorijum projekta na kursu
# (MATF-Software-Verification/2026_Analysis_commons-csv), tako da oba imaju isti sadrzaj.
#
#   seminarski/<fajl>  ->  <klon projekta>/<fajl>
#
#  1) proveri da je odrediste klon repozitorijuma projekta
#  2) ako u odredistu nema submodula commons-csv, doda ga na commit e14ef86
#  3) prenese sve fajlove koje git prati u seminarski/ i obrise one kojih vise nema
#  4) napravi commit (samo ako ima promena); sa --push ga i posalje na GitHub
#
# Upotreba:  ./sinhronizuj_projekat.sh [putanja_do_klona_projekta] [--push]
# Primer:    ./sinhronizuj_projekat.sh ~/2026_Analysis_commons-csv --push
#
set -euo pipefail

readonly OCEKIVANI_COMMIT="e14ef86d34211f9d1b9b6040c5f6dbafc93ba907"
readonly COMMONS_CSV_URL="https://github.com/apache/commons-csv.git"
readonly KOREN="$(cd "$(dirname "$0")" && pwd)"
readonly IZVOR="$KOREN/seminarski"

ODREDISTE="$HOME/2026_Analysis_commons-csv"
POSALJI=0
for a in "$@"; do
    case "$a" in
        --push) POSALJI=1 ;;
        *) ODREDISTE="$a" ;;
    esac
done

greska() { echo "GRESKA: $*" >&2; exit 1; }

# 1) Provera odredista
git -C "$ODREDISTE" rev-parse --git-dir >/dev/null 2>&1 \
    || greska "$ODREDISTE nije git repozitorijum. Prvo: git clone https://github.com/MATF-Software-Verification/2026_Analysis_commons-csv.git $ODREDISTE"
url="$(git -C "$ODREDISTE" config --get remote.origin.url || true)"
[[ "${url,,}" == *matf-software-verification/2026_analysis_commons-csv* ]] \
    || greska "origin u $ODREDISTE je '$url', a ne repozitorijum projekta"
[[ -z "$(git -C "$ODREDISTE" status --porcelain --ignore-submodules)" ]] \
    || greska "$ODREDISTE ima necommit-ovane izmene; prvo ih sredi (git status)"

echo "== Izvor:     $IZVOR ($(git -C "$KOREN" rev-parse --short HEAD))"
echo "== Odrediste: $ODREDISTE"

# 2) Submodul commons-csv
if ! git -C "$ODREDISTE" config -f .gitmodules --get submodule.commons-csv.path >/dev/null 2>&1; then
    echo "== Dodajem submodul commons-csv"
    git -C "$ODREDISTE" submodule add "$COMMONS_CSV_URL" commons-csv
fi
git -C "$ODREDISTE" submodule update --init commons-csv
git -C "$ODREDISTE/commons-csv" checkout -q "$OCEKIVANI_COMMIT"
git -C "$ODREDISTE" add commons-csv .gitmodules

# 3) Prenos fajlova: samo ono sto git prati u seminarski/ (bez submodula)
mapfile -d '' izvorni < <(git -C "$IZVOR" ls-files -z -- . ':!commons-csv')
[[ ${#izvorni[@]} -gt 0 ]] || greska "u $IZVOR nema fajlova koje git prati"

# brisanje fajlova koji su izbaceni iz seminarski/
declare -A postoji=()
for f in "${izvorni[@]}"; do postoji["$f"]=1; done
while IFS= read -r -d '' f; do
    [[ -n "${postoji[$f]:-}" ]] || git -C "$ODREDISTE" rm -q -- "$f"
done < <(git -C "$ODREDISTE" ls-files -z -- . ':!commons-csv' ':!.gitmodules')

# kopiranje (tar cuva putanje i dozvole, npr. izvrsne skripte)
(cd "$IZVOR" && printf '%s\0' "${izvorni[@]}" | tar --null -T - -cf -) | tar -xf - -C "$ODREDISTE"
git -C "$ODREDISTE" add -A

# 4) Commit i slanje
if git -C "$ODREDISTE" diff --cached --quiet; then
    echo "== Nema promena: projekat je vec sinhronizovan."
else
    git -C "$ODREDISTE" diff --cached --stat | tail -n 15
    git -C "$ODREDISTE" commit -q -m "Sinhronizacija sa Verifikacija-Softvera@$(git -C "$KOREN" rev-parse --short HEAD)"
    echo "== Napravljen commit: $(git -C "$ODREDISTE" log -1 --format='%h %s')"
fi

if [[ $POSALJI -eq 1 ]]; then
    git -C "$ODREDISTE" push origin HEAD
else
    echo "== Za slanje na GitHub: git -C $ODREDISTE push"
fi
