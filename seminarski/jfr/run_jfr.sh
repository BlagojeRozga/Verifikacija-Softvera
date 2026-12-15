#!/usr/bin/env bash
#
# run_jfr.sh - profajliranje Apache Commons CSV pomocu Java Flight Recorder-a (JFR).
#
#  1) proveri commit, izgradi Commons CSV iz njega i instaliraj ga u ~/.m2 (1.14.1)
#  2) izgradi opterecenje (CsvWorkload: parsiranje, zaglavlje, ispis)
#  3) pokreni opterecenje sa ukljucenim JFR-om (settings=profile) -> rezultati/csv.jfr
#  4) iz snimka izvuci: najtoplije metode (CPU uzorci), alokacije, GC, zakljucavanje
#  5) A/B merenje koje proverava hipotezu iz snimka (zakljucavanje u CSVPrinter-u)
#
# Snimak (rezultati/csv.jfr) se otvara i u JDK Mission Control (JMC) za graficki prikaz.
#
# Upotreba:  ./run_jfr.sh [putanja_do_commons-csv (podrazumevano ../commons-csv)] [sekundi]
# Primer:    ./run_jfr.sh ../commons-csv 30
#
set -euo pipefail

readonly OCEKIVANI_COMMIT="e14ef86d34211f9d1b9b6040c5f6dbafc93ba907"
readonly SEKUNDI="${2:-30}"
readonly DIR="$(cd "$(dirname "$0")" && pwd)"
# podrazumevano: git submodul commons-csv u korenu repozitorijuma
readonly PROJEKAT="${1:-$(cd "$DIR/.." && pwd)/commons-csv}"
readonly IZLAZ="$DIR/rezultati"
readonly ULAZ="$PROJEKAT/src/test/resources/org/apache/commons/csv/CSV-198/optd_por_public.csv"
readonly SNIMAK="$IZLAZ/csv.jfr"

greska() { echo "GRESKA: $*" >&2; exit 1; }

# jfr alat pise "Picked up JAVA_TOOL_OPTIONS" na izlaz ako je promenljiva postavljena - ne treba nam
unset JAVA_TOOL_OPTIONS _JAVA_OPTIONS || true

for alat in java jfr mvn; do
    command -v "$alat" >/dev/null || greska "$alat nije instaliran (potreban JDK 17+ i Maven)"
done
git -C "$PROJEKAT" rev-parse --git-dir >/dev/null 2>&1 || greska "$PROJEKAT nije git repozitorijum (git submodule update --init?)"
commit="$(git -C "$PROJEKAT" rev-parse HEAD)"
[[ "$commit" == "$OCEKIVANI_COMMIT" ]] || greska "pogresan commit $commit"
[[ "$SEKUNDI" =~ ^[0-9]+$ ]] || greska "broj sekundi mora biti ceo broj"
[[ -f "$ULAZ" ]] || greska "nema ulaznog fajla $ULAZ"

mkdir -p "$IZLAZ"

echo "== 1) Gradim Commons CSV ($commit) i instaliram ga u ~/.m2"
mvn -B -f "$PROJEKAT/pom.xml" install -DskipTests -Drat.skip=true -Djacoco.skip=true \
    -Dmaven.javadoc.skip=true > "$IZLAZ/mvn_install.log" 2>&1 \
    || { tail -n 20 "$IZLAZ/mvn_install.log"; greska "izgradnja Commons CSV nije uspela"; }

echo "== 2) Gradim opterecenje"
cd "$DIR"
mvn -B package dependency:build-classpath -Dmdep.outputFile=target/cp.txt \
    > "$IZLAZ/mvn_workload.log" 2>&1 || { tail -n 20 "$IZLAZ/mvn_workload.log"; greska "izgradnja opterecenja nije uspela"; }
readonly CP="$DIR/target/classes:$(cat target/cp.txt)"

echo "== 3) Snimam $SEKUNDI s sa JFR-om"
# settings=profile: cesce uzorkovanje (CPU uzorak na ~10-20 ms po niti) + uzorci alokacija
rm -f "$SNIMAK"
java -XX:StartFlightRecording=filename="$SNIMAK",settings=profile \
     -cp "$CP" rs.matf.vs.CsvWorkload "$ULAZ" "$SEKUNDI" 2>&1 \
     | grep -v 'jfr,startup' | tee "$IZLAZ/opterecenje.txt"

echo "== 4) Analiza snimka"
# Svi CPU uzorci sa dubinom steka 64 (podrazumevano je samo 5 okvira)
jfr print --events jdk.ExecutionSample --stack-depth 64 "$SNIMAK" > "$IZLAZ/uzorci.txt"
uzoraka="$(grep -c 'jdk.ExecutionSample' "$IZLAZ/uzorci.txt" || true)"

# Najvisi okvir steka = metoda koja se izvrsavala u trenutku uzorka ("self" vreme)
vrh_steka() {
    awk '/stackTrace = \[/{getline; sub(/line:.*/,""); gsub(/^ +| +$/,""); print}' "$IZLAZ/uzorci.txt" \
        | sort | uniq -c | sort -rn | head -n 15 \
        | awk -v n="$uzoraka" '{c=$1; $1=""; printf "%6.1f%%  %5d %s\n", 100*c/n, c, $0}'
}

# Prva metoda iz org.apache.commons.csv na steku = "kome u biblioteci pripada" taj uzorak
prva_csv_metoda() {
    awk '/stackTrace = \[/{f=1; next}
         f && /org\.apache\.commons\.csv\./ {sub(/line:/,"linija"); sub(/ *bci:.*/,""); gsub(/^ +| +$/,""); print; f=0}
         /^\]/{f=0}' "$IZLAZ/uzorci.txt" \
        | sort | uniq -c | sort -rn | head -n 15 \
        | awk -v n="$uzoraka" '{c=$1; $1=""; printf "%6.1f%%  %5d %s\n", 100*c/n, c, $0}'
}

# Alokacije: uzorci su tezinski (weight = procena bajtova), sabiramo po tipu objekta
alokacije() {
    jfr print --events jdk.ObjectAllocationSample "$SNIMAK" \
        | awk '/objectClass =/{sub(/ *\(classLoader.*/,""); sub(/.*objectClass = /,""); t=$0}
               /weight =/{w=$3; u=$4; if(u=="kB")w*=1024; else if(u=="MB")w*=1048576; else if(u=="GB")w*=1073741824; s[t]+=w; sum+=w}
               END{for(k in s) printf "%8.1f MB  %5.1f%%  %s\n", s[k]/1048576, 100*s[k]/sum, k}' \
        | sort -rn | head -n 8
}

gc() {
    jfr print --events jdk.GarbageCollection "$SNIMAK" \
        | awk '/sumOfPauses/{v=$3; if($4=="s")v*=1000; s+=v; n++} END{printf "%d sakupljanja, ukupno pauza %.1f ms\n", n, s}'
}

{
    echo "Commit:   $commit"
    echo "Datum:    $(date '+%Y-%m-%d %H:%M:%S')"
    echo "Java:     $(java -version 2>&1 | grep -m1 version)"
    echo "Trajanje: ${SEKUNDI}s, ulaz: CSV-198/optd_por_public.csv"
    echo
    echo "--- Propusnost (iz opterecenja) ---"
    grep -E 'Krugova|PARSIRANJE|ZAGLAVLJE|ISPIS' "$IZLAZ/opterecenje.txt"
    echo
    echo "--- CPU: najtoplije metode (vrh steka), ukupno $uzoraka uzoraka ---"
    vrh_steka
    echo
    echo "--- CPU: prva Commons CSV metoda na steku (sa linijom) ---"
    prva_csv_metoda
    echo
    echo "--- Alokacije po tipu (procena iz tezinskih uzoraka) ---"
    alokacije
    echo
    echo "--- GC ---"
    gc
    echo
    echo "--- Zakljucavanje (contention) ---"
    jfr summary "$SNIMAK" | grep -E 'jdk.JavaMonitorEnter |jdk.ThreadPark ' \
        | awk '{printf "%-22s %s dogadjaja\n", $1, $2}'
} > "$IZLAZ/sazetak.txt"

echo "== 5) A/B provera: cena zakljucavanja u CSVPrinter-u"
java -cp "$CP" rs.matf.vs.PrinterAB "$ULAZ" 10 2>&1 | tee "$IZLAZ/printer_ab.txt"
{ echo; echo "--- A/B: CSVPrinter (lock po vrednosti) vs CSVFormat.printRecord ---"; cat "$IZLAZ/printer_ab.txt"; } >> "$IZLAZ/sazetak.txt"

echo
cat "$IZLAZ/sazetak.txt"
echo
echo "Snimak za JDK Mission Control: $SNIMAK"
