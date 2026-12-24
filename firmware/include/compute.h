#ifndef COMPUTE_H
#define COMPUTE_H

typedef signed char int8;
typedef int int32;
typedef unsigned int uint32;


// Signed INT8 multiplication
int32 multiply_int8(int8 a, int8 b);


// Multiply-accumulate
int32 mac_int8(int32 acc, int8 a, int8 b);


// Vector dot product
int32 dot_product(
    const int8 *a,
    const int8 *b,
    uint32 length
);


// Fixed-size 2x2 matrix multiplication
void matrix_multiply_2x2(
    const int8 A[2][2],
    const int8 B[2][2],
    int32 C[2][2]
);

#endif
