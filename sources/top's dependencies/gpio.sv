`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/09/2026 02:47:53 PM
// Design Name: 
// Module Name: gpio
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


module gpio(
    input  logic        clk,
    input  logic        reset,

    input  logic        mem_read,
    input  logic        mem_write,

    input  logic [31:0] addr,
    input  logic [31:0] write_data,
    input  logic [2:0]  f3,

    input  logic [15:0] sw,
    output logic [15:0] led,

    output logic [31:0] read_data,
    output logic        access_fault
    );
    // LED and Switch addresses
    localparam logic [31:0] LED_ADDR =
        32'h20000000;

    localparam logic [31:0] SW_ADDR =
        32'h20000004;
    
    // Synchronize physical switches

    (* ASYNC_REG = "TRUE" *)
    logic [15:0] sw_sync1;

    (* ASYNC_REG = "TRUE" *)
    logic [15:0] sw_sync2;

    always_ff @(posedge clk) begin
        if (reset) begin
            sw_sync1 <= 16'b0;
            sw_sync2 <= 16'b0;
        end
        else begin
            sw_sync1 <= sw;
            sw_sync2 <= sw_sync1;
        end
    end
    
    // Access validation

    always_comb begin

        access_fault = 1'b0;

        if (mem_read || mem_write) begin

            // GPIO supports LW and SW only
            if (f3 != 3'b010)
                access_fault = 1'b1;

            else if (addr != LED_ADDR &&
                     addr != SW_ADDR)
                access_fault = 1'b1;

            else if (mem_write &&
                     addr == SW_ADDR)
                access_fault = 1'b1;

        end

    end
    
    // LED register write

    always_ff @(posedge clk) begin

        if (reset)
            led <= 16'b0;

        else if (mem_write &&
                 !access_fault &&
                 addr == LED_ADDR)

            led <= write_data[15:0];

    end
    
    // Combinational GPIO read

    always_comb begin

        read_data = 32'b0;

        if (mem_read && !access_fault) begin

            case (addr)

                LED_ADDR:
                    read_data = {16'b0, led};

                SW_ADDR:
                    read_data = {16'b0, sw_sync2};

                default:
                    read_data = 32'b0;

            endcase

        end

    end

endmodule
