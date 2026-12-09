/*
 * Mini CSV "lexer" u C-u: deli liniju na polja i pamti gde svako polje pocinje.
 * Podrzava navodnike ("a,b" je jedno polje) i "" unutar navodnika.
 * Namerno sadrzi gresku kakva se cesto vidja u pravim parserima.
 */
#include <klee/klee.h>
#include <assert.h>

#define MAX_POLJA 4
#define DUZINA 8

/* vraca broj polja ili -1 ako navodnik nije zatvoren */
int podeli(const char *linija, int n, int pocetak[MAX_POLJA]) {
    int polja = 0;
    int u_navodnicima = 0;
    pocetak[polja++] = 0;
    for (int i = 0; i < n; i++) {
        char c = linija[i];
        if (c == '"') {
            if (u_navodnicima && i + 1 < n && linija[i + 1] == '"')
                i++;                       /* "" unutar navodnika */
            else
                u_navodnicima = !u_navodnicima;
        } else if (c == ',' && !u_navodnicima) {
            pocetak[polja++] = i + 1;      /* GRESKA: nema provere polja < MAX_POLJA */
        }
    }
    return u_navodnicima ? -1 : polja;
}

int main(void) {
    char linija[DUZINA];
    int pocetak[MAX_POLJA];
    klee_make_symbolic(linija, sizeof(linija), "linija");
    int r = podeli(linija, DUZINA, pocetak);
    /* svojstvo: ako nema greske, broj polja je izmedju 1 i MAX_POLJA */
    if (r != -1)
        klee_assert(r >= 1 && r <= MAX_POLJA);
    return 0;
}
