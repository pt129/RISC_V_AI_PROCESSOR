`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/04/2026 05:00:59 PM
// Design Name: 
// Module Name: branch_comp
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


module branch_comp(
    input logic [31:0] rs1_data,
    input logic [31:0] rs2_data,
    input logic [2:0] f3,
    output logic proceed
    );
    always_comb begin
        case (f3)

            3'b000: proceed = (rs1_data == rs2_data); // BEQ

            3'b001: proceed = (rs1_data != rs2_data); // BNE

            3'b100: proceed =
                ($signed(rs1_data) < $signed(rs2_data)); // BLT

            3'b101: proceed =
                ($signed(rs1_data) >= $signed(rs2_data)); // BGE

            3'b110: proceed = (rs1_data < rs2_data); // BLTU

            3'b111: proceed = (rs1_data >= rs2_data); // BGEU

            default: proceed = 1'b0;

        endcase
    end
endmodule
