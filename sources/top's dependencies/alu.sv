`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/26/2026 11:31:45 PM
// Design Name: 
// Module Name: alu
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


module alu(
    input logic [3:0] alu_control,
    input logic [31:0] A,
    input logic [31:0] B, 
    output logic [31:0] result,
    output logic eqzero
    );
    
    always_comb begin
        case (alu_control)
            4'b0000: result = A + B;
            
            4'b0001: result = A - B;

            4'b0010: result = A & B;

            4'b0011: result = A | B;

            4'b0100: result = A ^ B;

            4'b0101: result = A << B[4:0];

            4'b0110: result = A >> B[4:0];

            4'b0111: result = $signed(A) >>> B[4:0];

            4'b1000: result =
                ($signed(A) < $signed(B))
                ? 32'd1 : 32'd0;

            4'b1001: result =
                (A < B) ? 32'd1 : 32'd0;

            default: result = 32'b0; 
        endcase
    end
    
    assign eqzero = (result == 32'b0);
endmodule
