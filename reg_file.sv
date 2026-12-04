`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/26/2026 11:23:15 PM
// Design Name: 
// Module Name: reg_file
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


module reg_file(
    input logic clk, reset, reg_write,
    
    input  logic [4:0]  rs1,
    input  logic [4:0]  rs2,
    input  logic [4:0]  rd,

    input  logic [31:0] write_data,


    output logic [31:0] rs1_data,
    output logic [31:0] rs2_data
    );
    
    logic [31:0] registers [0:31];
    
    // Asynchronous read ports
    assign rs1_data = (rs1 == 0) ? 32'b0 : registers[rs1];
    assign rs2_data = (rs2 == 0) ? 32'b0 : registers[rs2];

    // Synchronous write port
    always_ff @(posedge clk) begin
        if (reset) begin
            for (int i = 0; i < 32; i++)
                registers[i] <= 32'b0;
        end
        else if (reg_write && rd != 0) begin
            registers[rd] <= write_data;
        end
    end
endmodule
