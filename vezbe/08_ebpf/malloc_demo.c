#include <stdlib.h>
#include <unistd.h>
void* napravi(int n){ return malloc(n); }
int main(){ sleep(1); for(int i=0;i<1000;i++){ free(napravi(i*16)); } return 0; }
