# gdb: prekoracenje bafera (primer iz VS-materials 01_debugging)

    make
    echo wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww | ./sample     # 32 x 'w' -> "Password check verification passed!"
    gdb ./sample
    (gdb) break main.c:36
    (gdb) run                    # unesi 32 x w
    (gdb) print &pwd             # adresa niza
    (gdb) print &privileged      # 28 bajtova dalje
    (gdb) print/x privileged     # 0x77777777 = "wwww"
    (gdb) info locals

`make release` pravi verziju bez `-g`: u njoj gdb javlja `No symbol table is loaded`.
