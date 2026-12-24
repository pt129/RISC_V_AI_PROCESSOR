`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/01/2026 10:16:40 PM
// Design Name: 
// Module Name: cpu_tb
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


module cpu_tb;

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


    // 100 MHz clock
    initial clk = 1'b0;
    always #5 clk = ~clk;


    // Monitor instruction execution
    always @(posedge clk) begin

        if (!reset) begin

            $display(
                "PC=%h INSTR=%h RESULT=%h RD=%d",
                debug_pc,
                debug_instr,
                debug_result,
                dut.rd
            );

//            $display("opcode      = %b", dut.opcode);
//            $display("funct3      = %b", dut.funct3);
//            $display("funct7      = %b", dut.funct7);
//            $display("reg_write   = %b", dut.reg_write);
//            $display("alu_src     = %b", dut.alu_src);
//            $display("alu_control = %b", dut.alu_control);
//            $display("illegal     = %b", dut.illegal);
            if (debug_illegal)
                $fatal(1, "Unsupported instruction");

        end

    end


    // Check register value
    task automatic check_reg (
        input int reg_num,
        input logic [31:0] expected
    );

        if (dut.rf_inst.registers[reg_num]
            !== expected)

            $fatal(
                1,
                "FAIL: x%0d = %h, expected %h",
                reg_num,
                dut.rf_inst.registers[reg_num],
                expected
            );

        else

            $display(
                "PASS: x%0d = %0d",
                reg_num,
                $signed(expected)
            );

    endtask


    initial begin

        reset = 1'b1;

        // Hold reset for two clock cycles
        repeat (2) @(negedge clk);

        reset = 1'b0;

        // Execute ten instructions
        repeat (10) @(negedge clk);

        // Verify final register contents
        check_reg(0,  32'd0);
        check_reg(1,  32'd10);
        check_reg(2,  32'd20);
        check_reg(3,  32'd30);
        check_reg(4,  32'd20);
        check_reg(5,  32'd0);
        check_reg(6,  32'd30);
        check_reg(7,  32'd30);
        check_reg(8,  32'd40);
        check_reg(9,  -32'sd5);
        check_reg(10, -32'sd3);

        if (debug_pc !== 32'h00000028)
            $fatal(1, "Incorrect final PC");

        $display("ALL CPU TESTS PASSED");

        $finish;

    end

endmodule
