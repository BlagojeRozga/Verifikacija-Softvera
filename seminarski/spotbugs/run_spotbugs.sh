#!/usr/bin/env bash
#
# run_spotbugs.sh - staticka analiza Apache Commons CSV alatom SpotBugs.
#
#  1) proveri commit i prevede projekat (target/classes)
#  2) SpotBugs onako kako ga koriste odrzavaoci: mvn spotbugs:check sa filterom iz projekta
#  3) SpotBugs samostalno, BEZ filtera, effort=max, prag=low (sve sto alat moze da prijavi)
#  4) dve provere koje nalaze potvrdjuju izvrsavanjem (provere/*.java)
#  5) sazetak u rezultati/sazetak.txt, HTML izvestaj u rezultati/spotbugs.html
#
# Kod projekta se NE menja.
#
# Upotreba:  ./run_spotbugs.sh [putanja_do_commons-csv (podrazumevano ../commons-csv)]
#
set -euo pipefail

readonly OCEKIVANI_COMMIT="e14ef86d34211f9d1b9b6040c5f6dbafc93ba907"
readonly DIR="$(cd "$(dirname "$0")" && pwd)"
# podrazumevano: git submodul commons-csv u korenu repozitorijuma
readonly PROJEKAT="${1:-$(cd "$DIR/.." && pwd)/commons-csv}"
readonly IZLAZ="$DIR/rezultati"

greska() { echo "GRESKA: $*" >&2; exit 1; }
unset JAVA_TOOL_OPTIONS _JAVA_OPTIONS || true

for alat in java mvn git; do command -v "$alat" >/dev/null || greska "$alat nije instaliran"; done
git -C "$PROJEKAT" rev-parse --git-dir >/dev/null 2>&1 || greska "$PROJEKAT nije git repozitorijum (git submodule update --init?)"
commit="$(git -C "$PROJEKAT" rev-parse HEAD)"
[[ "$commit" == "$OCEKIVANI_COMMIT" ]] || greska "pogresan commit $commit"
mkdir -p "$IZLAZ"

echo "== 1+2) Prevodjenje i SpotBugs sa konfiguracijom projekta (mvn spotbugs:check)"
mvn -B -f "$PROJEKAT/pom.xml" compile spotbugs:check -Drat.skip=true > "$IZLAZ/mvn_spotbugs.log" 2>&1 \
    || { tail -n 30 "$IZLAZ/mvn_spotbugs.log"; greska "mvn spotbugs:check nije prosao"; }
projektni="$(grep -oE 'BugInstance size is [0-9]+' "$IZLAZ/mvn_spotbugs.log" | tail -n 1)"
verzija="$(grep -oE 'spotbugs:[0-9.]+:spotbugs' "$IZLAZ/mvn_spotbugs.log" | head -n 1)"
echo "   $verzija -> $projektni"

echo "== 3) SpotBugs samostalno: effort=max, prag=low, bez filtera"
cd "$DIR"
mvn -B -q dependency:build-classpath -Dmdep.outputFile=target/spotbugs-cp.txt > "$IZLAZ/mvn_cp.log" 2>&1 \
    || { tail -n 20 "$IZLAZ/mvn_cp.log"; greska "preuzimanje SpotBugs-a nije uspelo"; }
mvn -B -q -f "$PROJEKAT/pom.xml" dependency:build-classpath -Dmdep.includeScope=compile \
    -Dmdep.outputFile="$DIR/target/csv-aux-cp.txt" >> "$IZLAZ/mvn_cp.log" 2>&1
readonly SB_CP="$(cat target/spotbugs-cp.txt)"
readonly AUX_CP="$(cat target/csv-aux-cp.txt)"
readonly KLASE="$PROJEKAT/target/classes"

spotbugs() { java -cp "$SB_CP" edu.umd.cs.findbugs.FindBugs2 -effort:max -low -auxclasspath "$AUX_CP" "$@" 2>/dev/null; }
spotbugs "$KLASE" > "$IZLAZ/nalazi.txt"
spotbugs -html -output "$IZLAZ/spotbugs.html" "$KLASE"
spotbugs -xml:withMessages -output "$IZLAZ/spotbugs.xml" "$KLASE"
ukupno="$(wc -l < "$IZLAZ/nalazi.txt")"
echo "   nalaza: $ukupno"

echo "== 4) Provere izvrsavanjem"
readonly RUN_CP="$KLASE:$AUX_CP"
{
    echo "--- SE_TRANSIENT_FIELD_NOT_RESTORED (CSVRecord.parser)"
    java -cp "$RUN_CP" provere/SerijalizacijaZapisa.java
    echo "--- EI_EXPOSE_REP (CSVRecord.values())"
    java -cp "$RUN_CP" provere/IzlaganjeVrednosti.java
} 2>&1 | tee "$IZLAZ/provere.txt"

{
    echo "Commit:  $commit"
    echo "Datum:   $(date '+%Y-%m-%d %H:%M:%S')"
    echo "Java:    $(java -version 2>&1 | grep -m1 version)"
    echo
    echo "--- A) Konfiguracija projekta ($verzija, filter src/site/resources/spotbugs/spotbugs-exclude-filter.xml)"
    echo "$projektni"
    echo
    echo "--- B) Samostalno: effort=max, prag=low, bez filtera -> $ukupno nalaza"
    echo "Format: prioritet(H/M/L) kategorija(V=zlonamerni kod, B=los obrazac, D=sumnjiv stil) kod: opis"
    cat "$IZLAZ/nalazi.txt"
    echo
    echo "--- Po obrascu (iz spotbugs.xml: tip, prioritet 1=visok 2=srednji 3=nizak)"
    grep -oE '<BugInstance type="[A-Z_]+" priority="[0-9]"' "$IZLAZ/spotbugs.xml" \
        | sed -E 's/.*type="([A-Z_]+)" priority="([0-9])"/\1 (prioritet \2)/' | sort | uniq -c | sort -rn
    echo
    echo "--- C) Provere izvrsavanjem"
    cat "$IZLAZ/provere.txt"
} > "$IZLAZ/sazetak.txt"

echo
cat "$IZLAZ/sazetak.txt"
echo
echo "HTML izvestaj: $IZLAZ/spotbugs.html"
