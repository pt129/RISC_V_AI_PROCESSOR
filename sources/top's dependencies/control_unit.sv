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


module control_unit (
    input logic [6:0] opcode,
    input logic [2:0] f3,
    input logic [6:0] f7,

    output logic       reg_write,
    output logic       alu_rs2_src,
    output logic [3:0] alu_control,
    output logic       illegal,

    // Week 2 signals
    output logic       mem_read,
    output logic       mem_write,
    output logic       branch,
    output logic       jump,
    output logic       jalr,
    output logic       alu_pc_src,
    output logic [1:0] wb_sel
);

    always_comb begin

        // Default control signals
        reg_write   = 1'b0;
        alu_rs2_src = 1'b0;
        alu_control = 4'b0000;
        illegal     = 1'b0;

        mem_read    = 1'b0;
        mem_write   = 1'b0;
        branch      = 1'b0;
        jump        = 1'b0;
        jalr        = 1'b0;
        alu_pc_src  = 1'b0;
        wb_sel      = 2'b00;

        case (opcode)

            // R-type arithmetic
            7'b0110011: begin
                reg_write = 1'b1;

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


            // I-type arithmetic
            7'b0010011: begin
                reg_write   = 1'b1;
                alu_rs2_src = 1'b1;

                case (f3)
                    3'b000: alu_control = 4'b0000;
                    3'b111: alu_control = 4'b0010;
                    3'b110: alu_control = 4'b0011;
                    3'b100: alu_control = 4'b0100;
                    3'b010: alu_control = 4'b1000;
                    3'b011: alu_control = 4'b1001;

                    3'b001: begin
                        if (f7 == 7'b0000000)
                            alu_control = 4'b0101;
                        else
                            illegal = 1'b1;
                    end

                    3'b101: begin
                        if (f7 == 7'b0000000)
                            alu_control = 4'b0110;
                        else if (f7 == 7'b0100000)
                            alu_control = 4'b0111;
                        else
                            illegal = 1'b1;
                    end

                    default: illegal = 1'b1;
                endcase
            end


            // LOAD
            7'b0000011: begin
                reg_write   = 1'b1;
                alu_rs2_src = 1'b1;
                alu_control = 4'b0000;
                mem_read    = 1'b1;
                wb_sel      = 2'b01;

                case (f3)
                    3'b000, // LB
                    3'b001, // LH
                    3'b010, // LW
                    3'b100, // LBU
                    3'b101: // LHU
                        illegal = 1'b0;

                    default:
                        illegal = 1'b1;
                endcase
            end


            // STORE
            7'b0100011: begin
                alu_rs2_src = 1'b1;
                alu_control = 4'b0000;
                mem_write   = 1'b1;

                case (f3)
                    3'b000, // SB
                    3'b001, // SH
                    3'b010: // SW
                        illegal = 1'b0;

                    default:
                        illegal = 1'b1;
                endcase
            end


            // BRANCH
            7'b1100011: begin
                branch = 1'b1;

                case (f3)
                    3'b000, // BEQ
                    3'b001, // BNE
                    3'b100, // BLT
                    3'b101, // BGE
                    3'b110, // BLTU
                    3'b111: // BGEU
                        illegal = 1'b0;

                    default:
                        illegal = 1'b1;
                endcase
            end


            // JAL
            7'b1101111: begin
                reg_write = 1'b1;
                jump      = 1'b1;
                wb_sel    = 2'b10;
            end


            // JALR
            7'b1100111: begin
                reg_write   = 1'b1;
                jump        = 1'b1;
                jalr        = 1'b1;
                alu_rs2_src = 1'b1;
                wb_sel      = 2'b10;

                if (f3 != 3'b000)
                    illegal = 1'b1;
            end


            // LUI
            7'b0110111: begin
                reg_write = 1'b1;
                wb_sel    = 2'b11;
            end


            // AUIPC
            7'b0010111: begin
                reg_write   = 1'b1;
                alu_pc_src  = 1'b1;
                alu_rs2_src = 1'b1;
                alu_control = 4'b0000;
            end


            default:
                illegal = 1'b1;

        endcase


        // Disable side effects of invalid instructions
        if (illegal) begin
            reg_write = 1'b0;
            mem_read  = 1'b0;
            mem_write = 1'b0;
            branch    = 1'b0;
            jump      = 1'b0;
        end

    end

endmodule
