`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/30/2026 09:46:41 PM
// Design Name: 
// Module Name: cpu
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


module cpu (
    input logic clk,
    input logic reset,

    output logic [31:0] debug_pc,
    output logic [31:0] debug_instr,
    output logic [31:0] debug_result,
    output logic        debug_illegal
);

    // Program counter signals
    logic [31:0] curr_pc;
    logic [31:0] next_pc;

    // Instruction
    logic [31:0] instr;

    // Decoded instruction fields
    logic [6:0] opcode;
    logic [4:0] rd;
    logic [2:0] funct3;
    logic [4:0] rs1;
    logic [4:0] rs2;
    logic [6:0] funct7;

    // Register file
    logic [31:0] rs1_data;
    logic [31:0] rs2_data;

    // Immediate
    logic [31:0] imm12;

    // Control signals
    logic reg_write;
    logic alu_src;
    logic [3:0] alu_control;
    logic illegal;

    // ALU signals
    logic [31:0] alu_b;
    logic [31:0] alu_result;
    logic eqzero;


    // =========================
    // 1. Program counter
    // =========================

    assign next_pc = illegal ?
                     curr_pc : curr_pc + 32'd4;

    pc pc_inst (
        .clk(clk),
        .reset(reset),
        .next_pc(next_pc),
        .curr_pc(curr_pc)
    );


    // =========================
    // 2. Instruction memory
    // =========================

    instr_mem imem_inst (
        .addr(curr_pc),
        .instr(instr)
    );


    // =========================
    // 3. Instruction decoder
    // =========================

    decoder decoder_inst (
        .instr(instr),
        .opcode(opcode),
        .rd(rd),
        .f3(funct3),
        .rs1(rs1),
        .rs2(rs2),
        .f7(funct7)
    );


    // =========================
    // 4. Immediate generator
    // =========================

    imm_decoder imm_inst (
        .instr(instr),
        .out(imm12)
    );


    // =========================
    // 5. Control unit
    // =========================

    control_unit control_inst (
        // Inputs
        .opcode(opcode),
        .f3(funct3),
        .f7(funct7),
        // Outputs
        .reg_write(reg_write),
        .alu_rs2_src(alu_src),
        .alu_control(alu_control),
        .illegal(illegal)
    );


    // =========================
    // 6. Register file
    // =========================

    reg_file rf_inst (
        //Real-time control inputs
        .clk(clk),
        .reset(reset),
        .reg_write(reg_write),
        //Data inputs
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .write_data(alu_result),
        //Data outputs
        .rs1_data(rs1_data),
        .rs2_data(rs2_data)
    );


    // =========================
    // 7. ALU input multiplexer
    // =========================

    assign alu_b = alu_src ? imm12 : rs2_data;


    // =========================
    // 8. ALU
    // =========================

    alu alu_inst (
        //Inputs
        .A(rs1_data),
        .B(alu_b),
        .alu_control(alu_control),
        //Output
        .result(alu_result),
        .eqzero(eqzero)
    );


    // =========================
    // 9. Debug outputs
    // =========================

    assign debug_pc      = curr_pc;
    assign debug_instr   = instr;
    assign debug_result  = alu_result;
    assign debug_illegal = illegal;

endmodule
