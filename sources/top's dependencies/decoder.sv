`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/27/2026 10:25:38 PM
// Design Name: 
// Module Name: decoder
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


module decoder(
    input logic [31:0] instr,
    output logic [6:0] opcode,
    output logic [4:0] rd,
    output logic [2:0] f3,
    output logic [4:0] rs1,
    output logic [4:0] rs2,
    output logic [6:0] f7
    );
    
    assign opcode = instr[6:0];
    assign rd     = instr[11:7];
    assign f3 = instr[14:12];
    assign rs1    = instr[19:15];
    assign rs2    = instr[24:20];
    assign f7 = instr[31:25];
    
endmodule
