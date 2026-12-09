# Lekcija 05: fuzz testiranje

## libFuzzer (C++)
    sudo apt install -y clang libclang-rt-18-dev     # ako fali libclang_rt.asan...
    clang++ -g -fsanitize=fuzzer,address fuzz_me.cpp -o fuzz_me
    mkdir -p corpus && ./fuzz_me corpus/
    # -> heap-buffer-overflow u FuzzMe (fuzz_me.cpp:6), ulaz "FUZ" u crash-<hash>
    ./fuzz_me crash-*                                  # ponovi pad tim ulazom

## Jazzer (Java), primer iz materijala
    cd jazzer
    mvn test -Dtest=ParserTests                                     # regresioni rezim
    JAZZER_FUZZ=1 mvn test -Dtest='ParserTests#fuzzTestRoundTrip' -Djazzer.max_duration=30s

## Seminarski: ../../seminarski/jazzer/
