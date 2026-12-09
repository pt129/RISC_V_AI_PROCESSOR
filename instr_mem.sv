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

            // Initialize
            32'h00: instr = 32'h00500093;
            32'h04: instr = 32'h00000113;

            // Loop
            32'h08: instr = 32'h00110133;
            32'h0C: instr = 32'hFFF08093;
            32'h10: instr = 32'hFE009CE3;

            // Word memory access
            32'h14: instr = 32'h100001B7;
            32'h18: instr = 32'h0021A023;
            32'h1C: instr = 32'h0001A203;

            // Byte memory access
            32'h20: instr = 32'hFFF00293;
            32'h24: instr = 32'h00518223;
            32'h28: instr = 32'h00418303;
            32'h2C: instr = 32'h0041C383;

            // Function call
            32'h30: instr = 32'h00C0046F;
            32'h34: instr = 32'h00000497;
            32'h38: instr = 32'h00C0006F;

            // Function
            32'h3C: instr = 32'h00120213;
            32'h40: instr = 32'h00040067;

            // End: infinite loop
            32'h44: instr = 32'h0000006F;

            default: instr = 32'h00000013;

        endcase

    end

endmodule