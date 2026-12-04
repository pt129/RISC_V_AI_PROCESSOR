`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/30/2026 09:44:06 PM
// Design Name: 
// Module Name: instr_mem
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


module instr_mem (
    input  logic [31:0] addr,
    output logic [31:0] instr
);

    always_comb begin

        case (addr)

            32'h00000000: instr = 32'h00A00093;
            32'h00000004: instr = 32'h01400113;
            32'h00000008: instr = 32'h002081B3;
            32'h0000000C: instr = 32'h40118233;
            32'h00000010: instr = 32'h0020F2B3;
            32'h00000014: instr = 32'h0020E333;
            32'h00000018: instr = 32'h0020C3B3;
            32'h0000001C: instr = 32'h00209413;
            32'h00000020: instr = 32'hFFB00493;
            32'h00000024: instr = 32'h4014D513;

            // NOP: addi x0, x0, 0
            default: instr = 32'h00000013;

        endcase

    end

endmodule