/* Simulacija servisa: svaki "zahtev" otvori fajl i zaboravi da ga zatvori. */
#include <stdio.h>
#include <errno.h>
#include <string.h>
#include <unistd.h>

int main(void) {
    for (int zahtev = 1; ; zahtev++) {
        FILE *f = fopen("/etc/hostname", "r");
        if (f == NULL) {
            fprintf(stderr, "zahtev %d: GRESKA: %s\n", zahtev, strerror(errno));
            return 1;
        }
        usleep(50 * 1000);   /* 20 zahteva u sekundi */
    }
}
