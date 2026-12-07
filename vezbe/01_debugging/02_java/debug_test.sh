#!/usr/bin/env bash
#
# debug_test.sh - pokrece jedan Commons CSV test tako da ceka debager (JDWP, port 5005).
#
# Upotreba: ./debug_test.sh [putanja_do_commons-csv] [Klasa#metoda]
# Zatim, u drugom terminalu:
#   jdb -attach 5005 -sourcepath ~/commons-csv/src/main/java
#   > stop in org.apache.commons.csv.Lexer.readEscape
#   > run
#   > where / next / locals / print ch / cont
#
set -euo pipefail
PROJEKAT="${1:-$HOME/commons-csv}"
TEST="${2:-LexerTest#testEscapedCharacter}"

cd "$PROJEKAT"
# -Dmaven.surefire.debug: JVM sa testovima pokrece se sa
#   -agentlib:jdwp=transport=dt_socket,server=y,suspend=y,address=5005
# i ceka da se debager prikaci pre nego sto krene.
mvn -B test -Dtest="$TEST" -Dmaven.surefire.debug -Drat.skip
