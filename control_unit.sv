`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/27/2026 10:48:28 PM
// Design Name: 
// Module Name: control_unit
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


module control_unit(
    input logic [6:0] opcode,
    input logic [2:0] f3,
    input logic [6:0] f7,
    
    output logic reg_write, alu_rs2_src, illegal, 
    output logic [3:0] alu_control
    );
    
    always_comb begin

        // Default values
        reg_write     = 1'b0;
        alu_rs2_src   = 1'b0;
        alu_control   = 4'b0000;
        illegal       = 1'b0;

        case (opcode)

            // =====================
            // R-type instructions (imm_MUX_SEL = 0)
            // =====================

            7'b0110011: begin

                reg_write = 1'b1;
                alu_rs2_src = 1'b0;

                case ({f7, f3})

                    10'b0000000_000:
                        alu_control = 4'b0000; // ADD

                    10'b0100000_000:
                        alu_control = 4'b0001; // SUB

                    10'b0000000_111:
                        alu_control = 4'b0010; // AND

                    10'b0000000_110:
                        alu_control = 4'b0011; // OR

                    10'b0000000_100:
                        alu_control = 4'b0100; // XOR

                    10'b0000000_001:
                        alu_control = 4'b0101; // SLL

                    10'b0000000_101:
                        alu_control = 4'b0110; // SRL

                    10'b0100000_101:
                        alu_control = 4'b0111; // SRA

                    10'b0000000_010:
                        alu_control = 4'b1000; // SLT

                    10'b0000000_011:
                        alu_control = 4'b1001; // SLTU

                    default:
                        illegal = 1'b1;

                endcase

            end

            // =====================
            // I-type instructions (imm_MUX_SEL = 1)
            // =====================

            7'b0010011: begin

                reg_write = 1'b1;
                alu_rs2_src = 1'b1;

                case (f3)

                    3'b000:
                        alu_control = 4'b0000; // ADDI

                    3'b111:
                        alu_control = 4'b0010; // ANDI

                    3'b110:
                        alu_control = 4'b0011; // ORI

                    3'b100:
                        alu_control = 4'b0100; // XORI

                    3'b010:
                        alu_control = 4'b1000; // SLTI

                    3'b011:
                        alu_control = 4'b1001; // SLTIU

                    3'b001: begin
                        if (f7 == 7'b0000000)
                            alu_control = 4'b0101;
                        else
                            illegal = 1'b1;
                    end

                    3'b101: begin
                        if (f7 == 7'b0000000)
                            alu_control = 4'b0110; // SRLI
                        else if (f7 == 7'b0100000)
                            alu_control = 4'b0111; // SRAI
                        else
                            illegal = 1'b1;
                    end

                    default:
                        illegal = 1'b1;

                endcase

            end

            default:
                illegal = 1'b1;

        endcase

        // Unsupported instructions must not
        // modify the register file.
        if (illegal)
            reg_write = 1'b0;

    end
    
endmodule
