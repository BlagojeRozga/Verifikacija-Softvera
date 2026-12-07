/*
 * Primer "iz prakse" za strace: program koji ne kaze ZASTO ne radi.
 * Trazi konfiguraciju na tri mesta i, ako je ne nadje, ispise samo
 * neodredjenu poruku. strace otkriva koje putanje je probao.
 */
#include <stdio.h>
#include <stdlib.h>

int main(void) {
    const char *home = getenv("HOME");
    char u_home[512];
    snprintf(u_home, sizeof(u_home), "%s/.config/aplikacija/config.ini",
             home ? home : "");

    const char *putanje[] = {
        "./aplikacija.ini",
        u_home,
        "/etc/aplikacija/config.ini",
    };

    for (int i = 0; i < 3; i++) {
        FILE *f = fopen(putanje[i], "r");
        if (f != NULL) {
            printf("Aplikacija radi (konfiguracija: %s)\n", putanje[i]);
            fclose(f);
            return 0;
        }
    }

    fprintf(stderr, "Greska: aplikacija ne moze da se pokrene.\n");
    return 1;
}
