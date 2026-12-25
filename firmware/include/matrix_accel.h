#ifndef MATRIX_ACCEL_H
#define MATRIX_ACCEL_H

enum matrix_rc {
    MATRIX_OK = 0, MATRIX_ARGUMENT = 1, MATRIX_BUSY = 2,
    MATRIX_HW_ERROR = 3, MATRIX_TIMEOUT = 4
};

struct matrix_cycles {
    unsigned command_poll;  // Counter sample before command to sample after DONE
    unsigned total;         // Includes packing, operand writes and 16 result reads
};

// Single caller. Flat row-major arrays A[4*K], B[K*4], C[16].
// The caller supplies all storage. Timing output is valid only on success.
int matrix_run(const signed char *a, const signed char *b, unsigned k,
               int *c, struct matrix_cycles *cycles);
void matrix_demo(void);
#endif
