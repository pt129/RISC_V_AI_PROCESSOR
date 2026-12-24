`timescale 1ns/1ps
// C[4][4] = A[4][K] * B[K][4]. Lane 0 is bits [7:0].
// On load, bank=0 writes column addr of A, bank=1 writes row addr of B.
// Reset clears controller/results, not operand storage. Initialize all K pairs.
module matmul4 (
    input  logic clk, reset,
    input  logic load, bank,
    input  logic [5:0] addr,
    input  logic [31:0] data_in,
    input  logic start,
    input  logic [6:0] length,
    output logic busy, done, error,
    input  logic [3:0] result_sel,
    output logic signed [31:0] result
);
    typedef enum logic [1:0] {IDLE, RUN, CAPTURE} state_t;
    state_t state;
    logic [5:0] k, last_k;
    logic [31:0] a_cols [0:63];
    logic [31:0] b_rows [0:63];
    logic [31:0] a_word, b_word;
    logic signed [31:0] sums [0:15];
    logic signed [31:0] saved [0:15];
    logic accept, run_mac;

    assign busy = state != IDLE;
    assign accept = start && !busy && !reset && length >= 1 && length <= 64;
    assign run_mac = state == RUN;
    assign a_word = a_cols[k];
    assign b_word = b_rows[k];
    assign result = saved[result_sel];

    always_ff @(posedge clk) begin
        if (load && !busy && !start && !reset) begin
            if (bank) b_rows[addr] <= data_in;
            else      a_cols[addr] <= data_in;
        end
    end

    // One fixed MAC per output. In cycle k, broadcast A[:,k] and B[k,:].
    for (genvar r=0; r<4; r++) begin : rows
        for (genvar c=0; c<4; c++) begin : cols
            localparam int P = 4*r+c;
            mac_int8 mac (
                .clk(clk), .reset(reset), .clear(accept), .valid(run_mac),
                .a($signed(a_word[8*r +: 8])),
                .b($signed(b_word[8*c +: 8])),
                .acc(sums[P])
            );
        end
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            k <= 0;
            last_k <= 0;
            done <= 0;
            error <= 0;
            for (int p=0; p<16; p++) saved[p] <= 0;
        end else begin
            case (state)
                IDLE: if (start) begin
                    done <= 0;
                    error <= !accept;
                    if (accept) begin
                        k <= 0;
                        // Low six bits of K-1. K=64 gives 63.
                        last_k <= length[5:0] - 6'd1;
                        state <= RUN;
                    end
                end
                RUN: begin
                    if (k == last_k) state <= CAPTURE;
                    else k <= k + 6'd1;
                end
                CAPTURE: begin
                    // Last MAC update became visible after the preceding edge.
                    for (int p=0; p<16; p++) saved[p] <= sums[p];
                    done <= 1;
                    state <= IDLE;
                end
                default: begin
                    state <= IDLE;
                    done <= 0;
                    error <= 1;
                end
            endcase
        end
    end
endmodule
