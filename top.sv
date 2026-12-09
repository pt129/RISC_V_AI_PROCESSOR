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


module top(
    input  logic        clk,
    input  logic        reset,
    output logic [15:0] led
    );
    
    // Reset synchronizer
    logic [1:0] reset_sync = 2'b11;

    always_ff @(posedge clk) begin

        reset_sync <= {reset_sync[0], reset};

    end


    // CPU debug signals
    logic [31:0] debug_pc;
    logic [31:0] debug_instr;
    logic [31:0] debug_result;
    logic        debug_illegal;


    // Instantiate the CPU
    cpu cpu_inst (

        .clk(clk),
        .reset(reset_sync[1]),

        .debug_pc(debug_pc),
        .debug_instr(debug_instr),
        .debug_result(debug_result),
        .debug_illegal(debug_illegal),

        .debug_led(led)

    );
endmodule
