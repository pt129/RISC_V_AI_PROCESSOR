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
    output logic        debug_illegal,
    output logic [15:0] debug_led
);
    // Program counter signals
    logic [31:0] curr_pc;
    logic [31:0] next_pc;
    logic [31:0] pc_candidate;

    // Instruction
    logic [31:0] instr;

    // Decoded instruction fields
    logic [6:0] opcode;
    logic [4:0] rd, rs1, rs2;
    logic [2:0] funct3;
    logic [6:0] funct7;

    // Register file
    logic [31:0] rs1_data, rs2_data;
    logic [31:0] writeback_data;

    // Immediate
    logic [31:0] imm12;

    // Control signals
    logic reg_write;
    logic alu_src;
    logic [3:0] alu_control;
    logic decode_illegal;
    logic illegal;

    // ALU signals
    logic [31:0] alu_a, alu_b;
    logic [31:0] alu_result;
    logic eqzero;
    
    //Control unit signals for load, store, branch and jump type instructions
    // New Week 2 signals
    logic mem_read;
    logic mem_write;
    logic branch;
    logic jump;
    logic jalr;
    logic alu_pc_src;
    logic [1:0] wb_sel;
    
    // Branch
    logic branch_taken;
    logic pc_fault;

    // Data memory
    logic [31:0] mem_data;
    logic access_fault;


    // =========================
    // 1. Program counter
    // =========================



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
        .illegal(decode_illegal),
        //updates for load/store/jump/branch instructions
        .mem_read(mem_read),
        .mem_write(mem_write),
        .branch(branch),
        .jump(jump),
        .jalr(jalr),
        .alu_pc_src(alu_pc_src),
        .wb_sel(wb_sel)
    );


    // =========================
    // 6. Register file
    // =========================

    reg_file rf_inst (
        //Real-time control inputs
        .clk(clk),
        .reset(reset),
        .reg_write(reg_write && !illegal),
        //Data inputs
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .write_data(writeback_data),
        //Data outputs
        .rs1_data(rs1_data),
        .rs2_data(rs2_data)
    );


    // =========================
    // 7. ALU input multiplexer
    // =========================
    assign alu_a = alu_pc_src ? curr_pc : rs1_data;
    assign alu_b = alu_src ? imm12 : rs2_data;


    // =========================
    // 8. ALU
    // =========================

    alu alu_inst (
        //Inputs
        .A(alu_a),
        .B(alu_b),
        .alu_control(alu_control),
        //Output
        .result(alu_result),
        .eqzero(eqzero)
    );

    // 9. Branch comparator

    branch_comp branch_inst (
        .rs1_data(rs1_data),
        .rs2_data(rs2_data),
        .f3(funct3),
        .proceed(branch_taken)
    );

    // 10. Data memory

    data_mem dmem_inst (
        .clk(clk),
        //Input signals
        .mem_read(mem_read),
        .mem_write(mem_write && !reset),
        //Input data
        .addr(alu_result),
        .write_data(rs2_data),
        .f3(funct3),
        //Outputs
        .read_data(mem_data),
        .access_fault(access_fault)
    );

    // 11. Writeback multiplexer

    always_comb begin
        case (wb_sel)

            2'b00:
                writeback_data = alu_result;

            2'b01:
                writeback_data = mem_data;

            2'b10:
                writeback_data = curr_pc + 32'd4;

            2'b11:
                writeback_data = imm12;

            default:
                writeback_data = 32'b0;

        endcase
    end
    
    // 12. Next PC selection

    always_comb begin

        pc_candidate = curr_pc + 32'd4;

        if (jump) begin

            if (jalr)
                pc_candidate =
                    alu_result & 32'hFFFFFFFE;
            else
                pc_candidate = curr_pc + imm12;

        end
        else if (branch && branch_taken)
            pc_candidate = curr_pc + imm12;

    end
    
    // 13. Fault detection

    assign pc_fault =
        (pc_candidate[1:0] != 2'b00); //Fault means instruction not divisible by 4

    assign illegal =
        decode_illegal || access_fault || pc_fault;

    assign next_pc = illegal ?
                     curr_pc : pc_candidate;
    // =========================
    // 14. Debug outputs
    // =========================

    assign debug_pc      = curr_pc;
    assign debug_instr   = instr;
    assign debug_result  = alu_result;
    assign debug_illegal = illegal;

    always_ff @(posedge clk) begin

    if (reset)
        debug_led <= 16'b0;

    else if (mem_write &&
             !illegal &&
             funct3 == 3'b010 &&
             alu_result == 32'h10000000)

        debug_led <= rs2_data[15:0];

    end
endmodule
