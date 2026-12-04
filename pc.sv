`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/26/2026 11:17:40 PM
// Design Name: 
// Module Name: pc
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


module pc(
    input logic reset, clk,
    input logic [31:0] next_pc,
    output logic [31:0] curr_pc
    );
    
    always_ff @(posedge clk) begin
        if (reset)
            curr_pc <= 32'b0;
        else        
            curr_pc <= next_pc;
    end
    
endmodule
