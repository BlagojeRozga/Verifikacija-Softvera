#!/bin/bash
# Pokrece primere 01-04 i 06 unutar klee/klee:3.0 kontejnera (folder montiran na ~/vs).
BC="clang -emit-llvm -c -g -O0 -Xclang -disable-O0-optnone"
echo "######## 01 even"
cd ~/vs/01_intro && $BC even_sym.c && klee even_sym.bc 2>&1 | grep -E 'ERROR|done'
for t in klee-last/*.ktest; do ktest-tool $t | grep -E "ktest file|int "; done
echo "######## 02"
cd ~/vs/02_err_semantic && $BC bad_even_sym.c && klee bad_even_sym.bc 2>&1 | grep -E 'ERROR|done'
ls klee-last/ | grep err
for t in klee-last/*.ktest; do ktest-tool $t | grep -E "ktest file|int "; done
klee-stats klee-last
echo "######## 03 pointer"
cd ~/vs/03_err_pointer && $BC pointer_error_sym.c
klee pointer_error_sym.bc 2>&1 | grep -E 'ERROR|done: (completed|generated|partially)'
ls klee-last | grep err; for e in klee-last/*.ptr.err; do t=${e%.ptr.err}.ktest; ktest-tool $t | grep 'int '; done
echo "--- emit-all-errors"
klee --emit-all-errors pointer_error_sym.bc 2>&1 | grep -E 'done: (completed|generated)'
ls klee-last | grep -c ptr.err
echo "######## 04"
cd ~/vs/04_libc && $BC password_sym.c
time klee --optimize --libc=uclibc --posix-runtime password_sym.bc -sym-arg 100 2>&1 | grep -E 'ERROR|done: (completed|generated)'
e=$(ls klee-last/*assert.err); ktest-tool ${e%.assert.err}.ktest | grep -E "name: 'arg00'|text" | head -2
echo "######## 06 csv (sa greskom)"
cd ~/vs/06_csv && $BC csv_polja.c
klee --search=dfs csv_polja.bc 2>&1 | grep -E 'ERROR|done: (completed|generated)'
for e in klee-last/*.err; do echo "== $e"; head -2 $e | tail -1; ktest-tool ${e%.*.err}.ktest | grep -E 'text|hex'; done
klee-stats klee-last
echo "######## 06 csv (ispravljeno)"
cd ~/vs/06_csv && $BC csv_polja_ispravno.c
klee csv_polja_ispravno.bc 2>&1 | grep -E 'ERROR|done: (completed|generated)'; ls klee-last | grep -c err; klee-stats klee-last | tail -2
