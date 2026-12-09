`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/08/2026 08:34:30 PM
// Design Name: 
// Module Name: cpu_tb_2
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


module cpu_tb_2;

    logic clk;
    logic reset;

    logic [31:0] debug_pc;
    logic [31:0] debug_instr;
    logic [31:0] debug_result;
    logic debug_illegal;

    cpu dut (
        .clk(clk),
        .reset(reset),

        .debug_pc(debug_pc),
        .debug_instr(debug_instr),
        .debug_result(debug_result),
        .debug_illegal(debug_illegal)
    );


    initial clk = 1'b0;
    always #5 clk = ~clk;


    // Monitor execution

    always @(posedge clk) begin
        if (!reset) begin

            $display(
                "PC=%h INSTR=%h ALU=%h WB=%h",
                debug_pc,
                debug_instr,
                debug_result,
                dut.writeback_data
            );

            $display(
                "BRANCH=%b TAKEN=%b MR=%b MW=%b",
                dut.branch,
                dut.branch_taken,
                dut.mem_read,
                dut.mem_write
            );

            if (debug_illegal !== 1'b0)
                $fatal(1,
                    "CPU FAULT at PC=%h", debug_pc);

        end
    end


    // Register checking task

    task automatic check_reg (
        input int reg_num,
        input logic [31:0] expected
    );

        if (dut.rf_inst.registers[reg_num]
            !== expected)

            $fatal(1,
                "FAIL: x%0d=%h expected=%h",
                reg_num,
                dut.rf_inst.registers[reg_num],
                expected
            );

        else

            $display(
                "PASS: x%0d = %h (%0d)",
                reg_num,
                expected,
                $signed(expected)
            );

    endtask


    // Main test

    initial begin

        reset = 1'b1;

        repeat (2) @(negedge clk);
        reset = 1'b0;

        // Allow sufficient time for the program
        repeat (80) @(negedge clk);

        // Check final PC
        if (debug_pc !== 32'h00000044)
            $fatal(1, "Program did not finish");

        // Verify registers
        check_reg(0, 32'd0);
        check_reg(1, 32'd0);
        check_reg(2, 32'd15);
        check_reg(3, 32'h10000000);
        check_reg(4, 32'd16);
        check_reg(5, 32'hFFFFFFFF);
        check_reg(6, 32'hFFFFFFFF);
        check_reg(7, 32'd255);
        check_reg(8, 32'h00000034);
        check_reg(9, 32'h00000034);

        // Verify memory
        if (dut.dmem_inst.memory[0] !== 32'd15)
            $fatal(1, "Word store failed");

        if (dut.dmem_inst.memory[1][7:0]
            !== 8'hFF)
            $fatal(1, "Byte store failed");

        $display("ALL WEEK 2 TESTS PASSED");

        $finish;

    end
endmodule
