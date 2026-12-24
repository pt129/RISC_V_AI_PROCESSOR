`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/04/2026 05:07:24 PM
// Design Name: 
// Module Name: data_mem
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


module data_mem (
    input  logic        clk,
    input  logic        mem_read,
    input  logic        mem_write,

    input  logic [31:0] addr,
    input  logic [31:0] write_data,
    input  logic [2:0]  f3,

    output logic [31:0] read_data,
    output logic        access_fault
);

    localparam logic [31:0] BASE = 32'h10000000;
    localparam logic [31:0] LIMIT = 32'h10000400;

    logic [31:0] memory [0:255];

    logic [7:0] word_index;
    logic [4:0] shift_amt;
    logic [31:0] shifted_word;

    assign word_index = addr[9:2];

    // Byte offset * 8
    assign shift_amt = {addr[1:0], 3'b000};

    assign shifted_word =
        memory[word_index] >> shift_amt;


    // Address and alignment checks
    always_comb begin
        access_fault = 1'b0;

        if (mem_read || mem_write) begin

            if (addr < BASE || addr >= LIMIT)
                access_fault = 1'b1;

            case (f3)

                // Byte access
                3'b000, 3'b100: begin
                end

                // Halfword: address divisible by 2
                3'b001, 3'b101:
                    if (addr[0] != 1'b0)
                        access_fault = 1'b1;

                // Word: address divisible by 4
                3'b010:
                    if (addr[1:0] != 2'b00)
                        access_fault = 1'b1;

                default:
                    access_fault = 1'b1;

            endcase
        end
    end


    // Combinational memory read
    always_comb begin
        read_data = 32'b0;

        if (mem_read && !access_fault) begin
            case (f3)

                // LB: signed byte
                3'b000:
                    read_data =
                        {{24{shifted_word[7]}},
                          shifted_word[7:0]};

                // LH: signed halfword
                3'b001:
                    read_data =
                        {{16{shifted_word[15]}},
                          shifted_word[15:0]};

                // LW: full word
                3'b010:
                    read_data = shifted_word;

                // LBU: unsigned byte
                3'b100:
                    read_data =
                        {24'b0, shifted_word[7:0]};

                // LHU: unsigned halfword
                3'b101:
                    read_data =
                        {16'b0, shifted_word[15:0]};

                default:
                    read_data = 32'b0;

            endcase
        end
    end


    // Synchronous memory write
    always_ff @(posedge clk) begin
        if (mem_write && !access_fault) begin
            case (f3)

                // SB
                3'b000:
                    memory[word_index]
                          [shift_amt +: 8]
                        <= write_data[7:0];

                // SH
                3'b001:
                    memory[word_index]
                          [shift_amt +: 16]
                        <= write_data[15:0];

                // SW
                3'b010:
                    memory[word_index]
                        <= write_data;

                default: begin
                end

            endcase
        end
    end

endmodule
