`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/30/2026 09:44:06 PM
// Design Name: 
// Module Name: instr_mem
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


module instr_mem (

    // Instruction fetch interface
    input  logic [31:0] addr,
    output logic [31:0] instr,

    // CPU data access interface
    input  logic        mem_read,
    input  logic        mem_write,

    input  logic [31:0] data_addr,
    input  logic [2:0]  f3,

    output logic [31:0] read_data,
    output logic        access_fault

);

    // ========================================
    // 1. ROM configuration
    // ========================================

    localparam integer ROM_WORDS = 2048;

    localparam logic [31:0] ROM_LIMIT =
        32'h00002000;


    // 2048 words x 32 bits = 8192 bytes

    logic [31:0] rom [0:ROM_WORDS-1];


    // Internal data read signals

    logic [31:0] data_word;
    logic [31:0] shifted_word;


    // ========================================
    // 2. Initialize ROM
    // ========================================

    initial begin

        $readmemh(
            "C:/fpga/riscv_lab8/program.mem",
            rom
        );

    end


    // ========================================
    // 3. Instruction fetch interface
    // ========================================

    always_comb begin

        instr = 32'h00000000;

        if ((addr < ROM_LIMIT) &&
            (addr[1:0] == 2'b00))
        begin

            instr = rom[addr[12:2]];

        end

    end


    // ========================================
    // 4. Read addressed ROM word
    // ========================================

    always_comb begin

        data_word = 32'h00000000;

        if (data_addr < ROM_LIMIT) begin

            data_word = rom[data_addr[12:2]];

        end

    end


    // ========================================
    // 5. Select addressed byte
    // ========================================

    always_comb begin

        case (data_addr[1:0])

            2'b00:
                shifted_word = data_word;

            2'b01:
                shifted_word = data_word >> 8;

            2'b10:
                shifted_word = data_word >> 16;

            2'b11:
                shifted_word = data_word >> 24;

            default:
                shifted_word = 32'h0;

        endcase

    end


    // ========================================
    // 6. Data load and fault detection
    // ========================================

    always_comb begin

        read_data    = 32'h00000000;
        access_fault = 1'b0;


        // ROM must not be written

        if (mem_write) begin

            access_fault = 1'b1;

        end


        else if (mem_read) begin

            if (data_addr >= ROM_LIMIT) begin

                access_fault = 1'b1;

            end


            else begin

                case (f3)

                    // LB: Load signed byte
                    3'b000: begin

                        read_data = {
                            {24{shifted_word[7]}},
                            shifted_word[7:0]
                        };

                    end


                    // LH: Load signed halfword
                    3'b001: begin

                        if (data_addr[0] != 1'b0)
                            access_fault = 1'b1;

                        else
                            read_data = {
                                {16{shifted_word[15]}},
                                shifted_word[15:0]
                            };

                    end


                    // LW: Load word
                    3'b010: begin

                        if (data_addr[1:0] != 2'b00)
                            access_fault = 1'b1;

                        else
                            read_data = data_word;

                    end


                    // LBU: Load unsigned byte
                    3'b100: begin

                        read_data = {
                            24'b0,
                            shifted_word[7:0]
                        };

                    end


                    // LHU: Load unsigned halfword
                    3'b101: begin

                        if (data_addr[0] != 1'b0)
                            access_fault = 1'b1;

                        else
                            read_data = {
                                16'b0,
                                shifted_word[15:0]
                            };

                    end


                    default: begin

                        access_fault = 1'b1;

                    end

                endcase

            end

        end

    end

endmodule