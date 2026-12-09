# Lekcija 06: profajliranje instrumentacijom (Valgrind)

    sudo apt install -y valgrind

## Memcheck: greške u radu sa memorijom
    gcc -O0 -g 03_malloc.c -o malloc.out && valgrind --leak-check=full ./malloc.out
    #  -> Invalid free (dupli free, free adrese sa steka), 19 bytes definitely lost
    gcc -O0 -g 01_uninitialized.c -o uninit.out && valgrind --track-origins=yes ./uninit.out
    #  -> Conditional jump ... depends on uninitialised value(s), linija 6
    gcc -O0 -g 01_invalid_read.c -o read.out && ./read.out; echo $?   # bez Valgrinda: tiho, exit 0
    valgrind ./read.out                                              # -> Invalid read of size 1, linija 9

## Massif: potrošnja hipa kroz vreme
    gcc -O0 -g massif_example.c -o massif.out
    valgrind --tool=massif --time-unit=B --massif-out-file=massif.data ./massif.out
    ms_print massif.data | head -40          # vrh ~19.7 KB

## Callgrind: gde se troši vreme (graf poziva)
    g++ -O0 -g prime.cpp -o prime.out
    valgrind --tool=callgrind --callgrind-out-file=callgrind.data ./prime.out
    callgrind_annotate callgrind.data | head -20   # isPrime ~95.6% instrukcija

## Helgrind: trka za podacima između niti
    gcc -O0 -g -pthread 04_simpleDataRace.c -o race.out
    valgrind --tool=helgrind ./race.out      # -> Possible data race ... linije 16 i 7
