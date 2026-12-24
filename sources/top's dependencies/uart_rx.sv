`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/10/2026 09:35:45 PM
// Design Name: 
// Module Name: uart_rx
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


module uart_rx #(
    parameter integer CLKS_PER_BIT = 868
)(
    input  logic       clk,
    input  logic       reset,

    input  logic       rx,

    output logic [7:0] data_out,
    output logic       valid
);

    typedef enum logic [1:0] {
        IDLE,
        START,
        DATA,
        STOP
    } state_t;

    state_t state;

    logic [$clog2(CLKS_PER_BIT)-1:0] count;

    logic [2:0] bit_index;
    logic [7:0] rx_data;

    // Synchronize asynchronous RX input

    (* ASYNC_REG = "TRUE" *)
    logic rx_sync1;

    (* ASYNC_REG = "TRUE" *)
    logic rx_sync2;

    always_ff @(posedge clk) begin

        if (reset) begin

            rx_sync1 <= 1'b1;
            rx_sync2 <= 1'b1;

        end
        else begin

            rx_sync1 <= rx;
            rx_sync2 <= rx_sync1;

        end
    end
    
    // Receiver state machine

    always_ff @(posedge clk) begin

        if (reset) begin

            state     <= IDLE;
            count     <= '0;
            bit_index <= 3'd0;
            rx_data   <= 8'd0;
            data_out  <= 8'd0;
            valid     <= 1'b0;

        end

        else begin

            // Valid is a one-cycle pulse
            valid <= 1'b0;

            case (state)

                IDLE: begin

                    count     <= '0;
                    bit_index <= 3'd0;

                    if (!rx_sync2)
                        state <= START;

                end


                START: begin

                    // Check center of start bit

                    if (count == CLKS_PER_BIT/2-1) begin

                        count <= '0;

                        if (!rx_sync2)
                            state <= DATA;

                        else
                            state <= IDLE;

                    end
                    else
                        count <= count + 1'b1;

                end


                DATA: begin

                    if (count == CLKS_PER_BIT-1) begin

                        count <= '0;

                        rx_data[bit_index] <= rx_sync2;

                        if (bit_index == 3'd7) begin

                            bit_index <= 3'd0;
                            state     <= STOP;

                        end
                        else
                            bit_index <= bit_index + 1'b1;

                    end
                    else
                        count <= count + 1'b1;

                end


                STOP: begin

                    if (count == CLKS_PER_BIT-1) begin

                        count <= '0;
                        state <= IDLE;

                        // Accept only valid stop bit
                        if (rx_sync2) begin

                            data_out <= rx_data;
                            valid    <= 1'b1;

                        end

                    end
                    else
                        count <= count + 1'b1;

                end


                default: state <= IDLE;

            endcase

        end

    end
endmodule