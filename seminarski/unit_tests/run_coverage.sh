#!/usr/bin/env bash
#
# run_coverage.sh - meri pokrivenost koda (JaCoCo) za Apache Commons CSV:
#   1) "pre":   samo postojeci testovi projekta
#   2) "posle": postojeci testovi + nasi novi testovi iz foldera tests/
# Rezultati: rezultati/jacoco_pre/, rezultati/jacoco_posle/, rezultati/pokrivenost.txt
#
# Upotreba:  ./run_coverage.sh [putanja_do_commons-csv (podrazumevano ../commons-csv)] [folder_za_rezultate]
#
set -euo pipefail

readonly OCEKIVANI_COMMIT="e14ef86d34211f9d1b9b6040c5f6dbafc93ba907"
readonly SKRIPTA_DIR="$(cd "$(dirname "$0")" && pwd)"
# podrazumevano: git submodul commons-csv u korenu repozitorijuma
readonly PROJEKAT="${1:-$(cd "$SKRIPTA_DIR/.." && pwd)/commons-csv}"
readonly IZLAZ="${2:-$SKRIPTA_DIR/rezultati}"
readonly NOVI_TESTOVI="$SKRIPTA_DIR/tests"
readonly CILJ_TESTOVI="$PROJEKAT/src/test/java"

greska() { echo "GRESKA: $*" >&2; exit 1; }

command -v mvn >/dev/null || greska "mvn nije instaliran"
git -C "$PROJEKAT" rev-parse --git-dir >/dev/null 2>&1 || greska "$PROJEKAT nije git repozitorijum (git submodule update --init?)"
commit="$(git -C "$PROJEKAT" rev-parse HEAD)"
[[ "$commit" == "$OCEKIVANI_COMMIT" ]] || greska "pogresan commit $commit"
[[ -z "$(git -C "$PROJEKAT" status --porcelain)" ]] || greska "projekat ima lokalne izmene (git status)"

# Spisak nasih test fajlova (relativne putanje, npr. org/apache/commons/csv/SeminarskiTest.java)
mapfile -t fajlovi < <(cd "$NOVI_TESTOVI" && find . -name '*.java' | sed 's|^\./||')

# Ciscenje: nase testove uvek uklanjamo iz projekta, cak i ako skripta pukne (Ctrl+C, greska)
ukloni_nase_testove() {
    for f in "${fajlovi[@]}"; do rm -f "$CILJ_TESTOVI/$f"; done
}
trap ukloni_nase_testove EXIT

mkdir -p "$IZLAZ"

# Jedno merenje: mvn clean test + jacoco:report, kopiranje izvestaja
izmeri() {
    local naziv="$1"
    echo "== Merenje: $naziv"
    # -Drat.skip: Apache RAT proverava licencna zaglavlja; nase test fajlove ne proveravamo
    mvn -B -f "$PROJEKAT/pom.xml" clean test jacoco:report -Drat.skip=true > "$IZLAZ/mvn_$naziv.log" 2>&1 \
        || { tail -n 30 "$IZLAZ/mvn_$naziv.log"; greska "mvn nije uspeo ($naziv), vidi $IZLAZ/mvn_$naziv.log"; }
    grep -E 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' "$IZLAZ/mvn_$naziv.log" | tail -n 1
    rm -rf "$IZLAZ/jacoco_$naziv"
    cp -r "$PROJEKAT/target/site/jacoco" "$IZLAZ/jacoco_$naziv"
}

# Zbir iz jacoco.csv: kolone 4..13 su *_MISSED / *_COVERED za INSTRUCTION, BRANCH, LINE, COMPLEXITY, METHOD
sazetak() {
    awk -F, 'NR > 1 { for (i = 4; i <= 13; i++) s[i] += $i }
        END {
            split("INSTRUCTION BRANCH LINE COMPLEXITY METHOD", ime, " ")
            for (k = 0; k < 5; k++) {
                m = s[4 + 2*k]; c = s[5 + 2*k]
                printf "  %-12s %7.2f%%  (%d/%d, promaseno %d)\n", ime[k+1], 100*c/(c+m), c, c+m, m
            }
        }' "$1"
}

izmeri pre

for f in "${fajlovi[@]}"; do
    mkdir -p "$(dirname "$CILJ_TESTOVI/$f")"
    cp "$NOVI_TESTOVI/$f" "$CILJ_TESTOVI/$f"
done
echo "Dodato novih test fajlova: ${#fajlovi[@]}"
izmeri posle

{
    echo "Commit: $commit"
    echo "Datum:  $(date '+%Y-%m-%d %H:%M:%S')"
    echo
    echo "PRE (postojeci testovi):"
    sazetak "$IZLAZ/jacoco_pre/jacoco.csv"
    echo
    echo "POSLE (+ nasi testovi):"
    sazetak "$IZLAZ/jacoco_posle/jacoco.csv"
} | tee "$IZLAZ/pokrivenost.txt"

echo
echo "HTML izvestaj: $IZLAZ/jacoco_posle/index.html"
