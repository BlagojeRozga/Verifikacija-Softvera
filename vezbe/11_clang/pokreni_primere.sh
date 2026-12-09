#!/usr/bin/env bash
# Lekcija 11: Clang staticki analizator, scan-build i sanitizeri.
# Potrebno: sudo apt install -y clang clang-tools clang-tidy (i libclang-rt-18-dev za sanitizere)
cd "$(dirname "$0")"
readonly KOREN="$(pwd)"

echo "######## 1) clang --analyze (tekstualni izlaz sa putanjom)"
cd "$KOREN/01_static_analyzer/examples_individual"
for f in 01_struct_access.c 03_out_of_bounds.c 04_minval.c 05_divzero.c 07_malloc.c 09_invalid_read.c 14_watch_your_pointers.c; do
    echo "=== $f"
    clang --analyze -Xanalyzer -analyzer-checker=core,security,unix,deadcode,alpha.security \
        -Xanalyzer -analyzer-output=text "$f" -o /dev/null 2>&1 | grep -E 'warning:'
done
echo; echo "--- putanja za 07_malloc.c (note = korak putanje)"
clang --analyze -Xanalyzer -analyzer-output=text 07_malloc.c -o /dev/null 2>&1 | grep -E 'warning:|note:' | cut -c1-110

echo; echo "######## 2) scan-build nad vecim primerom (Puzzles), HTML u scan-build-izvestaj/"
cd "$KOREN/01_static_analyzer/examples_make/Puzzles"
scan-build -o "$KOREN/scan-build-izvestaj" -enable-checker core,deadcode,optin,security,unix \
    clang++ -g -c main.cpp Puzzle.cpp 2>&1 | grep -E 'warning:.*\[|bugs found'
rm -f main.o Puzzle.o

echo; echo "######## 3) sanitizeri"
cd "$KOREN/02_sanitizers"
make -s 2>&1 | grep -v -i warning
for p in asan ubsan lsan tsan; do
    echo "=== $p (losa verzija)"
    "./${p}_bad.out" 2>&1 | grep -m3 -E 'ERROR: |runtime error|WARNING: ThreadSanitizer|SUMMARY'
    "./${p}_fixed.out" >/dev/null 2>&1 && echo "    ispravljena verzija: exit 0"
done
make -s clean
