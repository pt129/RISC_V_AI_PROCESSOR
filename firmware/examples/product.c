#include "matrix_accel.h"

// Link with the board driver. Keep constants in ROM.
int product_example(void) {
    static const signed char a[] = {1,2,3,4,-1,0,0,1};
    static const signed char b[] = {5,-6,1,0,7,-8,0,1};
    static const int expected[] = {19,-22,1,2,43,-50,3,4,-5,6,-1,0,7,-8,0,1};
    int c[16];
    struct matrix_cycles timing;
    int rc = matrix_run(a,b,2,c,&timing);
    if (rc) return rc;
    for (int i=0; i<16; i++)
        if (c[i] != expected[i]) return 5;
    return 0;
}
