`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/10/2026 09:25:37 PM
// Design Name: 
// Module Name: uart_tx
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


module uart_tx #(
    parameter integer CLKS_PER_BIT = 868
)(
    input  logic       clk,
    input  logic       reset,

    input  logic       start,
    input  logic [7:0] data_in,

    output logic       tx,
    output logic       busy    
    );
    
    // States for tx buffer
    typedef enum logic [1:0] {
        IDLE,
        START,
        DATA,
        STOP
    } state_t;

    state_t state;
    
    logic [$clog2(CLKS_PER_BIT)-1:0] count;

    logic [2:0] bit_index;
    logic [7:0] tx_data;
    
    assign busy = (state != IDLE);

    // Serial output selection
    always_comb begin
        case (state)

            IDLE:  tx = 1'b1;

            START: tx = 1'b0;

            DATA:  tx = tx_data[bit_index];

            STOP:  tx = 1'b1;

            default: tx = 1'b1;

        endcase
    end

    // Transmitter state machine
    always_ff @(posedge clk) begin

        if (reset) begin

            state     <= IDLE;
            count     <= '0;
            bit_index <= 3'd0;
            tx_data   <= 8'd0;

        end

        else begin

            case (state)

                IDLE: begin

                    count     <= '0;
                    bit_index <= 3'd0;

                    if (start) begin

                        tx_data <= data_in;
                        state   <= START;

                    end
                end

                // Continue counting 0 start bit transmission until CLKS_PER_BIT cycles passed
                START: begin

                    if (count == CLKS_PER_BIT-1) begin

                        count <= '0;
                        state <= DATA;

                    end
                    else
                        count <= count + 1'b1;

                end


                DATA: begin

                    if (count == CLKS_PER_BIT-1) begin

                        count <= '0;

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

                    end
                    else
                        count <= count + 1'b1;

                end


                default: state <= IDLE;

            endcase

        end

    end
endmodule
