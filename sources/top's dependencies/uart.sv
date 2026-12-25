`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/10/2026 09:50:10 PM
// Design Name: 
// Module Name: uart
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


module uart #(
    parameter integer CLKS_PER_BIT = 434
)(
    input  logic        clk,
    input  logic        reset,

    input  logic        mem_read,
    input  logic        mem_write,

    input  logic [31:0] addr,
    input  logic [31:0] write_data,
    input  logic [2:0]  f3,

    input  logic        uart_rx,
    output logic        uart_tx,

    output logic [31:0] read_data,
    output logic        access_fault
);

    localparam logic [31:0] DATA_ADDR =
        32'h30000000;

    localparam logic [31:0] STATUS_ADDR =
        32'h30000004;


    // Transmitter signals
    logic tx_start;
    logic tx_busy;

    // Receiver signals
    logic [7:0] rx_byte;
    logic rx_valid;

    // Receive buffer
    logic [7:0] rx_buffer;
    logic rx_ready;
    logic rx_overrun;

    logic consume_rx;


    // =========================
    // 1. Transmitter
    // =========================

    uart_tx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) tx_inst (

        .clk(clk),
        .reset(reset),

        .start(tx_start),
        .data_in(write_data[7:0]),

        .tx(uart_tx),
        .busy(tx_busy)

    );


    // =========================
    // 2. Receiver
    // =========================

    uart_rx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) rx_inst (

        .clk(clk),
        .reset(reset),

        .rx(uart_rx),

        .data_out(rx_byte),
        .valid(rx_valid)

    );


    // =========================
    // 3. Access validation
    // =========================

    always_comb begin

        access_fault = 1'b0;

        if (mem_read || mem_write) begin

            // Only LW and SW supported
            if (f3 != 3'b010)
                access_fault = 1'b1;

            else if (addr != DATA_ADDR &&
                     addr != STATUS_ADDR)
                access_fault = 1'b1;

            // Status register is read-only
            else if (mem_write &&
                     addr == STATUS_ADDR)
                access_fault = 1'b1;

            // Cannot write while TX is busy
            else if (mem_write &&
                     addr == DATA_ADDR &&
                     tx_busy)
                access_fault = 1'b1;

            // Cannot read an empty RX buffer
            else if (mem_read &&
                     addr == DATA_ADDR &&
                     !rx_ready)
                access_fault = 1'b1;

        end

    end


    // =========================
    // 4. TX request
    // =========================

    assign tx_start =
        mem_write &&
        !access_fault &&
        !reset &&
        addr == DATA_ADDR;


    // =========================
    // 5. RX consume request
    // =========================

    assign consume_rx =
        mem_read &&
        !access_fault &&
        !reset &&
        addr == DATA_ADDR;


    // =========================
    // 6. Receive buffer
    // =========================

    always_ff @(posedge clk) begin

        if (reset) begin

            rx_buffer  <= 8'd0;
            rx_ready   <= 1'b0;
            rx_overrun <= 1'b0;

        end

        else begin

            if (consume_rx)
                rx_ready <= 1'b0;

            if (rx_valid) begin

                if (!rx_ready || consume_rx) begin

                    rx_buffer <= rx_byte;
                    rx_ready  <= 1'b1;

                end

                else begin

                    // Keep old unread byte
                    rx_overrun <= 1'b1;

                end

            end

        end

    end


    // =========================
    // 7. Read multiplexer
    // =========================

    always_comb begin

        read_data = 32'd0;

        if (mem_read && !access_fault) begin

            case (addr)

                DATA_ADDR:
                    read_data = {24'd0, rx_buffer};

                STATUS_ADDR:
                    read_data = {
                        29'd0,
                        rx_overrun,
                        rx_ready,
                        !tx_busy
                    };

                default:
                    read_data = 32'd0;

            endcase

        end

    end
endmodule
