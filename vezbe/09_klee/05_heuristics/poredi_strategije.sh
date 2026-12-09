cd "$(dirname "$0")"
printf "%-9s %-12s %-9s %9s %8s %s\n" fajl strategija optimize testova vreme ishod
for f in ex010-1 ex010-2 ex015-1 ex015-2 ex020-2; do
  clang -emit-llvm -c -g -O0 -Xclang -disable-O0-optnone $f.c 2>/dev/null
  for s in dfs random-path; do
   for o in ne da; do
    [ $o = da ] && O=-optimize || O=
    t0=$EPOCHREALTIME
    out=$(klee -exit-on-error $O --search=$s --max-time=60s $f.bc 2>&1)
    t=$(awk -v a=$t0 -v b=$EPOCHREALTIME 'BEGIN{printf "%.1f", b-a}')
    n=$(ls klee-last/*.ktest 2>/dev/null | wc -l)
    if echo "$out" | grep -q 'divide by zero'; then r="NASAO deljenje nulom"; else r="nije nasao (limit 60s)"; fi
    printf "%-9s %-12s %-9s %9s %7ss %s\n" $f $s $o "$n" "$t" "$r"
   done
  done
done
