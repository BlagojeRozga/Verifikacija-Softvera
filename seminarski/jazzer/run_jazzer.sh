#!/usr/bin/env bash
#
# run_jazzer.sh - fuzz testiranje Apache Commons CSV alatom Jazzer.
#
#  1) proveri commit, izgradi Commons CSV iz njega i instaliraj ga u ~/.m2 (verzija 1.14.1)
#  2) regresioni rezim: fuzz testovi se pokrenu kao obicni JUnit testovi
#  3) fuzz rezim: svaki fuzz test radi zadati broj sekundi (JAZZER_FUZZ=1)
#  4) logovi, pronadjeni ulazi (crash-*) i sazetak idu u rezultati/
#
# Upotreba:  ./run_jazzer.sh [putanja_do_commons-csv (podrazumevano ../commons-csv)] [sekundi_po_testu]
# Primer:    ./run_jazzer.sh ../commons-csv 60
#
set -euo pipefail

readonly OCEKIVANI_COMMIT="e14ef86d34211f9d1b9b6040c5f6dbafc93ba907"
readonly SEKUNDI="${2:-60}"
readonly DIR="$(cd "$(dirname "$0")" && pwd)"
# podrazumevano: git submodul commons-csv u korenu repozitorijuma
readonly PROJEKAT="${1:-$(cd "$DIR/.." && pwd)/commons-csv}"
readonly IZLAZ="$DIR/rezultati"
readonly TESTOVI=(parserNePucaNaProizvoljnomUlazu zapisPaCitanjeDajeIsto zapisPaCitanjeSaProizvoljnimFormatom)

greska() { echo "GRESKA: $*" >&2; exit 1; }

command -v mvn >/dev/null || greska "mvn nije instaliran"
git -C "$PROJEKAT" rev-parse --git-dir >/dev/null 2>&1 || greska "$PROJEKAT nije git repozitorijum (git submodule update --init?)"
commit="$(git -C "$PROJEKAT" rev-parse HEAD)"
[[ "$commit" == "$OCEKIVANI_COMMIT" ]] || greska "pogresan commit $commit"
[[ "$SEKUNDI" =~ ^[0-9]+$ ]] || greska "broj sekundi mora biti ceo broj"

mkdir -p "$IZLAZ"

echo "== 1) Gradim Commons CSV ($commit) i instaliram ga u ~/.m2"
# -DskipTests: testove biblioteke ne pokrecemo ovde (to radi unit_tests/run_tests.sh)
# -Drat.skip / -Djacoco.skip / -Dmaven.javadoc.skip: preskacemo provere koje nisu potrebne za jar
mvn -B -f "$PROJEKAT/pom.xml" install -DskipTests -Drat.skip=true -Djacoco.skip=true \
    -Dmaven.javadoc.skip=true > "$IZLAZ/mvn_install.log" 2>&1 \
    || { tail -n 20 "$IZLAZ/mvn_install.log"; greska "izgradnja Commons CSV nije uspela"; }

cd "$DIR"

echo "== 2) Regresioni rezim (fuzz testovi kao obicni JUnit testovi)"
mvn -B test > "$IZLAZ/regresija.log" 2>&1 || { tail -n 30 "$IZLAZ/regresija.log"; greska "regresioni testovi nisu prosli"; }
grep -E 'Tests run: [0-9]+, Failures' "$IZLAZ/regresija.log" | tail -n 1

echo "== 3) Fuzz rezim, $SEKUNDI s po testu"
rm -f "$DIR"/crash-*
{
    echo "Commit: $commit"
    echo "Datum:  $(date '+%Y-%m-%d %H:%M:%S')"
    echo "Trajanje po testu: ${SEKUNDI}s"
    echo
} > "$IZLAZ/sazetak.txt"

for t in "${TESTOVI[@]}"; do
    log="$IZLAZ/fuzz_$t.log"
    echo "-- $t"
    # JAZZER_FUZZ=1 ukljucuje generisanje novih ulaza; bez njega Jazzer samo ponavlja sacuvane ulaze.
    # Pad testa ovde NIJE greska skripte - to je nalaz, pa nastavljamo dalje (|| true).
    JAZZER_FUZZ=1 mvn -B test -Dtest="CsvFuzzTest#$t" -Djazzer.max_duration="${SEKUNDI}s" > "$log" 2>&1 || true

    izvrsenja="$(grep -oE '^Done [0-9]+ runs' "$log" | awk '{print $2}' | tail -n 1)"
    if grep -q 'FuzzTestFinding\|Test unit written to' "$log"; then
        ishod="NALAZ: $(grep -m1 -oE '(AssertionFailedError|[A-Za-z.]*Exception)[^|]*' "$log" | head -c 150)"
    else
        ishod="bez nalaza"
    fi
    printf '  %-38s izvrsenja: %-10s %s\n' "$t" "${izvrsenja:-?}" "$ishod" | tee -a "$IZLAZ/sazetak.txt"
done

# Pronadjene ulaze (crash-*) cuvamo uz rezultate
if compgen -G "$DIR/crash-*" > /dev/null; then
    mkdir -p "$IZLAZ/nalazi"
    mv "$DIR"/crash-* "$IZLAZ/nalazi/"
    echo "Pronadjeni ulazi sacuvani u: $IZLAZ/nalazi/"
fi
echo
echo "Sazetak: $IZLAZ/sazetak.txt"
