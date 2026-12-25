`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/08/2026 09:04:35 PM
// Design Name: 
// Module Name: top
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module top (
    input  logic        clk,
    input  logic        reset,

    input  logic [15:0] sw,
    output logic [15:0] led,

    input  logic uart_rx,
    output logic uart_tx
);

    // =====================================
    // 1. Clock generation
    // =====================================

    logic clk_50mhz;
    logic clk_locked;

    clk_wiz_0 clk_gen_inst (

        .clk_in1(clk),
        .clk_out1(clk_50mhz),

        .reset(reset),
        .locked(clk_locked)

    );


    // =====================================
    // 2. Reset synchronization
    // =====================================

    logic reset_request;

    assign reset_request =
        reset || !clk_locked;

    (* ASYNC_REG = "TRUE" *)
    logic [1:0] reset_sync = 2'b11;

    always_ff @(posedge clk_50mhz
                or posedge reset_request) begin

        if (reset_request)
            reset_sync <= 2'b11;

        else
            reset_sync <= {
                reset_sync[0], 1'b0
            };

    end


    // =====================================
    // 3. Debug signals
    // =====================================

    logic [31:0] debug_pc;
    logic [31:0] debug_instr;
    logic [31:0] debug_result;

    logic debug_illegal;


    // =====================================
    // 4. RISC-V processor
    // =====================================

    cpu cpu_inst (

        .clk(clk_50mhz),
        .reset(reset_sync[1]),

        .sw(sw),
        .led(led),

        .uart_rx(uart_rx),
        .uart_tx(uart_tx),

        .debug_pc(debug_pc),
        .debug_instr(debug_instr),
        .debug_result(debug_result),
        .debug_illegal(debug_illegal)

    );

endmodule