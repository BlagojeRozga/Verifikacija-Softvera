# Debagovanje Java testa (JDWP) na Commons CSV

Terminal 1:

    ./debug_test.sh ~/commons-csv
    # ... Listening for transport dt_socket at address: 5005

Terminal 2:

    jdb -attach 5005 -sourcepath ~/commons-csv/src/main/java
    > stop in org.apache.commons.csv.Lexer.readEscape
    > run
    Breakpoint hit: org.apache.commons.csv.Lexer.readEscape(), line=481
    > where        # LexerTest.testEscapedCharacter -> Lexer.nextToken -> parseSimpleToken -> readEscape
    > next
    > locals       # ch = 97  ('a')
    > cont

Ulaz testa je `character\aEscaped`. `\a` nije poznata escape sekvenca, pa
`readEscape` vraca EOF i token ostaje `character\aEscaped` (backslash se zadrzava).

Isto se radi iz IntelliJ/VS Code: "Remote JVM Debug" / "Attach" na localhost:5005.
