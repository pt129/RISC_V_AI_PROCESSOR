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

    input  logic [15:0] sw,
    output logic [15:0] led,

    input  logic uart_rx,
    output logic uart_tx,

    output logic [31:0] debug_pc,
    output logic [31:0] debug_instr,
    output logic [31:0] debug_result,
    output logic        debug_illegal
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
    logic [31:0] rs1_data;
    logic [31:0] rs2_data;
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
    logic [31:0] alu_a;
    logic [31:0] alu_b;
    logic [31:0] alu_result;
    logic eqzero;
    // Dedicated Address Generation Unit
    logic [31:0] mem_addr;
    // Memory and control flow
    logic mem_read;
    logic mem_write;
    logic branch;
    logic jump;
    logic jalr;
    logic alu_pc_src;
    logic [1:0] wb_sel;

    // Branch and PC fault
    logic branch_taken;
    logic pc_fault;

    // Final memory outputs
    logic [31:0] mem_data;
    logic access_fault;

    // =====================================
    // Peripheral bus signals
    // =====================================

    logic rom_sel;

    logic [31:0] rom_data;
    logic rom_fault;

    logic [31:0] bus_data;
    logic bus_fault;


    // =====================================
    // 1. Program counter
    // =====================================

    pc pc_inst (
        .clk(clk),
        .reset(reset),
        .next_pc(next_pc),
        .curr_pc(curr_pc)
    );


    // =====================================
    // 2. Dual-read instruction memory
    // Peripheral bus interface
    // =====================================

    instr_mem imem_inst (

        // Instruction fetch port
        .addr(curr_pc),
        .instr(instr),

        // ROM data access port
        .mem_read(mem_read &&
                  rom_sel && !reset),

        .mem_write(mem_write &&
                   rom_sel && !reset),

        .data_addr(mem_addr),
        .f3(funct3),

        .read_data(rom_data),
        .access_fault(rom_fault)

    );


    // =====================================
    // 3. Instruction decoder
    // =====================================

    decoder decoder_inst (
        .instr(instr),
        .opcode(opcode),
        .rd(rd),
        .f3(funct3),
        .rs1(rs1),
        .rs2(rs2),
        .f7(funct7)
    );


    // =====================================
    // 4. Immediate generator
    // =====================================

    imm_decoder imm_inst (
        .instr(instr),
        .out(imm12)
    );


    // =====================================
    // 5. Control unit
    // =====================================

    control_unit control_inst (

        .opcode(opcode),
        .f3(funct3),
        .f7(funct7),

        .reg_write(reg_write),
        .alu_rs2_src(alu_src),
        .alu_control(alu_control),
        .illegal(decode_illegal),

        .mem_read(mem_read),
        .mem_write(mem_write),
        .branch(branch),
        .jump(jump),
        .jalr(jalr),
        .alu_pc_src(alu_pc_src),
        .wb_sel(wb_sel)

    );


    // =====================================
    // 6. Register file
    // =====================================

    reg_file rf_inst (

        .clk(clk),
        .reset(reset),

        .reg_write(reg_write && !illegal),

        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),

        .write_data(writeback_data),

        .rs1_data(rs1_data),
        .rs2_data(rs2_data)

    );


    // =====================================
    // 7. ALU input multiplexer
    // =====================================

    assign alu_a = alu_pc_src ?
                   curr_pc : rs1_data;

    assign alu_b = alu_src ?
                   imm12 : rs2_data;


    // =====================================
    // 8. ALU
    // =====================================

    alu alu_inst (

        .A(alu_a),
        .B(alu_b),

        .alu_control(alu_control),

        .result(alu_result),
        .eqzero(eqzero)

    );

    assign mem_addr = rs1_data + imm12;
    // =====================================
    // 9. Branch comparator
    // =====================================

    branch_comp branch_inst (

        .rs1_data(rs1_data),
        .rs2_data(rs2_data),

        .f3(funct3),

        .proceed(branch_taken)

    );


    // =====================================
    // 10. ROM address selection
    // Peripheral connection
    // =====================================

    assign rom_sel =
        (mem_addr < 32'h00002000);


    // =====================================
    // 11. Memory bus
    // UPDATED FOR SOC BUS
    // =====================================

    soc_bus bus_inst (

        .clk(clk),
        .reset(reset),

        .mem_read(mem_read && !rom_sel && !reset),
        .mem_write(mem_write && !rom_sel && !reset),

        .addr(mem_addr),
        .write_data(rs2_data),
        .f3(funct3),

        .sw(sw),
        .led(led),

        .uart_rx(uart_rx),
        .uart_tx(uart_tx),

        .read_data(bus_data),
        .access_fault(bus_fault)

    );


    // =====================================
    // 12. Memory multiplexer
    // Peripheral connection
    // =====================================

    assign mem_data =
        rom_sel ? rom_data : bus_data;

    assign access_fault =
        rom_sel ? rom_fault : bus_fault;


    // =====================================
    // 13. Writeback multiplexer
    // =====================================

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


    // =====================================
    // 14. Next PC selection
    // =====================================

    always_comb begin

        pc_candidate = curr_pc + 32'd4;

        if (jump) begin

            if (jalr)

                pc_candidate =
                    alu_result & 32'hFFFFFFFE;

            else

                pc_candidate =
                    curr_pc + imm12;

        end

        else if (branch && branch_taken)

            pc_candidate =
                curr_pc + imm12;

    end


    // =====================================
    // 15. Fault detection
    // =====================================

    assign pc_fault =
        (pc_candidate[1:0] != 2'b00);

    assign illegal =
        decode_illegal ||
        access_fault ||
        pc_fault;

    assign next_pc =
        illegal ? curr_pc : pc_candidate;


    // =====================================
    // 16. Debug outputs
    // =====================================

    assign debug_pc      = curr_pc;
    assign debug_instr   = instr;
    assign debug_result  = alu_result;
    assign debug_illegal = illegal;

endmodule