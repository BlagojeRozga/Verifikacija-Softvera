#!/usr/bin/env bash
#
# run_tests.sh - pokrece jedinicne testove projekta Apache Commons CSV
#                i cuva rezultate u folder sa rezultatima.
#
# Upotreba:  ./run_tests.sh [putanja_do_commons-csv (podrazumevano ../commons-csv)] [folder_za_rezultate]
# Primer:    ./run_tests.sh
#
set -euo pipefail

readonly OCEKIVANI_COMMIT="e14ef86d34211f9d1b9b6040c5f6dbafc93ba907"
readonly SKRIPTA_DIR="$(cd "$(dirname "$0")" && pwd)"
# podrazumevano: git submodul commons-csv u korenu repozitorijuma
readonly PROJEKAT="${1:-$(cd "$SKRIPTA_DIR/.." && pwd)/commons-csv}"
readonly IZLAZ="${2:-$SKRIPTA_DIR/rezultati}"

greska() {
    echo "GRESKA: $*" >&2
    exit 1
}

# 1) Provera alata
command -v java >/dev/null || greska "java nije instalirana (sudo apt install openjdk-17-jdk)"
command -v mvn  >/dev/null || greska "mvn nije instaliran (sudo apt install maven)"

# 2) Provera projekta i commit-a
git -C "$PROJEKAT" rev-parse --git-dir >/dev/null 2>&1 || greska "$PROJEKAT nije git repozitorijum (git submodule update --init?)"
commit="$(git -C "$PROJEKAT" rev-parse HEAD)"
[[ "$commit" == "$OCEKIVANI_COMMIT" ]] \
    || greska "pogresan commit $commit (ocekivan $OCEKIVANI_COMMIT)"

# 3) Pokretanje testova, izlaz ide i na ekran i u log
mkdir -p "$IZLAZ"
log="$IZLAZ/mvn_test.log"
echo "Projekat: $PROJEKAT (commit ${commit:0:8})"
echo "Log:      $log"

pocetak=$SECONDS
if mvn -B -f "$PROJEKAT/pom.xml" test 2>&1 | tee "$log"; then
    status=0
else
    status=$?
fi
trajanje=$(( SECONDS - pocetak ))

# 4) Kopiranje izvestaja (jedan .txt po test klasi)
rm -rf "$IZLAZ/surefire-reports"
cp -r "$PROJEKAT/target/surefire-reports" "$IZLAZ/" 2>/dev/null || true

# 5) Kratak sazetak
{
    echo "Datum:    $(date '+%Y-%m-%d %H:%M:%S')"
    echo "Commit:   $commit"
    echo "Java:     $(java -version 2>&1 | grep -m1 version)"
    echo "Trajanje: ${trajanje}s"
    echo "Status:   $status"
    grep -E '^\[(INFO|ERROR|WARNING)\] Tests run:' "$log" | tail -n 1 || echo "Nema rezultata testova"
} | tee "$IZLAZ/sazetak.txt"

exit "$status"
