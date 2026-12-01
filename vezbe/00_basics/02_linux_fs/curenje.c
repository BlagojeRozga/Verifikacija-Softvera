#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

int main(void) {
    for (int i = 1; i <= 10; i++) {
        char *buf = malloc(10 * 1024 * 1024);   /* 10 MB */
        memset(buf, 'x', 10 * 1024 * 1024);     /* stvarno ga koristimo */
        FILE *f = fopen("/etc/passwd", "r");    /* otvaramo, a nikad ne zatvaramo */
        (void)f;                                /* BAG: nema free(buf) ni fclose(f) */
        sleep(1);
    }
    return 0;
}
