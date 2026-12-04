`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/27/2026 10:41:59 PM
// Design Name: 
// Module Name: imm_decoder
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


module imm_decoder(
    input logic [31:0] instr,
    output logic [31:0] out
    );
    
    always_comb begin
        case (instr[6:0]) 
            // I-type instruction
            7'b0010011: out = {{20{instr[31]}}, instr[31:20]};
            default: out = 32'b0;
        endcase
    end
endmodule
