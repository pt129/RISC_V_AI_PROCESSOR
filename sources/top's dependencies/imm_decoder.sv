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
            // I-type instruction, LOAD and JALR
            7'b0010011,
            7'b0000011,
            7'b1100111:
                out = {{20{instr[31]}}, instr[31:20]};
            
            // S-type: store
            7'b0100011:
                out = {{20{instr[31]}},
                       instr[31:25],
                       instr[11:7]};

            // B-type: conditional branch
            7'b1100011:
                out = {{19{instr[31]}},
                       instr[31],
                       instr[7],
                       instr[30:25],
                       instr[11:8],
                       1'b0};

            // U-type: LUI and AUIPC
            7'b0110111,
            7'b0010111:
                out = {instr[31:12], 12'b0};

            // J-type: JAL
            7'b1101111:
                out = {{11{instr[31]}},
                       instr[31],
                       instr[19:12],
                       instr[20],
                       instr[30:21],
                       1'b0};
            
            default: out = 32'b0;
        endcase
    end
endmodule
