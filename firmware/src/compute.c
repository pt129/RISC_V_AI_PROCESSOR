#include "compute.h"

int32 multiply_int8(int8 a, int8 b)
{
    int32 x = a;
    int32 y = b;

    uint32 negative = 0;

    // Determine the sign
    if (x < 0) {
        x = -x;
        negative ^= 1u;
    }

    if (y < 0) {
        y = -y;
        negative ^= 1u;
    }

    uint32 multiplicand = (uint32)x;
    uint32 multiplier   = (uint32)y;
    uint32 product      = 0;

    // Process multiplier bits
    while (multiplier != 0) {

        if (multiplier & 1u) {

            product += multiplicand;

        }

        multiplicand <<= 1;

        multiplier >>= 1;
    }

    // Restore the sign
    if (negative)
        return -(int32)product;

    return (int32)product;
}

int32 mac_int8(int32 acc, int8 a, int8 b)
{
    int32 product = multiply_int8(a, b);

    return acc + product;
}

// a and b are 2 int8 arrays
int32 dot_product(
    const int8 *a,
    const int8 *b,
    uint32 length
)
{
    int32 acc = 0;

    for (uint32 i = 0; i < length; i++) {

        acc = mac_int8(acc, a[i], b[i]);

    }

    return acc;
}

void matrix_multiply_2x2(
    const int8 A[2][2],
    const int8 B[2][2],
    int32 C[2][2]
)
{
    for (uint32 i = 0; i < 2; i++) {

        for (uint32 j = 0; j < 2; j++) {

            int32 acc = 0;

            for (uint32 k = 0; k < 2; k++) {

                acc = mac_int8(
                    acc,
                    A[i][k],
                    B[k][j]
                );

            }

            C[i][j] = acc;
        }
    }
}
