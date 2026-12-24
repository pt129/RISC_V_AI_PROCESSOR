`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/16/2026 06:55:54 PM
// Design Name: 
// Module Name: cycle_counter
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


module cycle_counter (

    input  logic        clk,
    input  logic        reset,

    input  logic        mem_read,
    input  logic        mem_write,

    input  logic [31:0] addr,
    input  logic [2:0]  f3,

    output logic [31:0] read_data,
    output logic        access_fault

);

    localparam logic [31:0] COUNTER_ADDR =
        32'h30000100;

    logic [31:0] cycle_count;


    // ===================================
    // 1. Free-running hardware counter
    // ===================================

    always_ff @(posedge clk) begin

        if (reset)

            cycle_count <= 32'd0;

        else

            cycle_count <= cycle_count + 32'd1;

    end


    // ===================================
    // 2. Memory-mapped read interface
    // ===================================

    always_comb begin

        read_data    = 32'd0;
        access_fault = 1'b0;

        if (mem_read || mem_write) begin

            if (addr != COUNTER_ADDR)

                access_fault = 1'b1;

            else if (mem_write)

                access_fault = 1'b1;

            else if (f3 != 3'b010)

                access_fault = 1'b1;

            else

                read_data = cycle_count;

        end

    end

endmodule