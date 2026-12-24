`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/09/2026 02:55:06 PM
// Design Name: 
// Module Name: bus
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


module bus (
    input  logic        clk,
    input  logic        reset,

    input  logic        mem_read,
    input  logic        mem_write,

    input  logic [31:0] addr,
    input  logic [31:0] write_data,
    input  logic [2:0]  f3,

    input  logic [15:0] sw,
    output logic [15:0] led,

    input  logic        uart_rx,
    output logic        uart_tx,

    output logic [31:0] read_data,
    output logic        access_fault
);

    // Address selection signals

    logic ram_sel;
    logic gpio_sel;
    logic uart_sel;
    logic counter_sel;
    
    // RAM outputs

    logic [31:0] ram_data;
    logic [31:0] counter_data;
    
    logic ram_fault;
    logic counter_fault;
    // GPIO outputs

    logic [31:0] gpio_data;
    logic gpio_fault;
    
    // UART outputs
    logic [31:0] uart_data;
    logic uart_fault;


    // =========================
    // 1. Address decoder
    // =========================

    assign ram_sel =
        (addr >= 32'h10000000) &&
        (addr <  32'h10000400);

    assign gpio_sel =
        (addr == 32'h20000000) ||
        (addr == 32'h20000004);

    assign uart_sel =
        addr == 32'h30000000 ||
        addr == 32'h30000004;
    
    assign counter_sel =
    (addr == 32'h30000100);
    
    // =========================
    // 2. Data memory
    // =========================

    data_mem dmem_inst (

        .clk(clk),

        .mem_read(mem_read && ram_sel &&
                  !reset),

        .mem_write(mem_write && ram_sel &&
                   !reset),

        .addr(addr),
        .write_data(write_data),
        .f3(f3),

        .read_data(ram_data),
        .access_fault(ram_fault)

    );


    // =========================
    // 3. GPIO peripheral
    // =========================

    gpio gpio_inst (

        .clk(clk),
        .reset(reset),

        .mem_read(mem_read && gpio_sel &&
                  !reset),

        .mem_write(mem_write && gpio_sel &&
                   !reset),

        .addr(addr),
        .write_data(write_data),
        .f3(f3),

        .sw(sw),
        .led(led),

        .read_data(gpio_data),
        .access_fault(gpio_fault)

    );

    // =========================
    // 4. UART
    // =========================

    uart #(
        .CLKS_PER_BIT(434)
    ) uart_inst (

        .clk(clk),
        .reset(reset),

        .mem_read(mem_read &&
                  uart_sel && !reset),

        .mem_write(mem_write &&
                   uart_sel && !reset),

        .addr(addr),
        .write_data(write_data),
        .f3(f3),

        .uart_rx(uart_rx),
        .uart_tx(uart_tx),

        .read_data(uart_data),
        .access_fault(uart_fault)

    );

    // 4.1. Cycle Counter
    cycle_counter counter_inst (

        .clk(clk),
        .reset(reset),
    
        .mem_read(
            mem_read && counter_sel && !reset
        ),
    
        .mem_write(
            mem_write && counter_sel && !reset
        ),
    
        .addr(addr),
        .f3(f3),
    
        .read_data(counter_data),
    
        .access_fault(counter_fault)
    
    );
    // =========================
    // 5. Read and fault MUX
    // =========================

    always_comb begin

        read_data    = 32'b0;
        access_fault = 1'b0;

        if (!reset && (mem_read || mem_write)) begin

            if (ram_sel) begin

                read_data    = ram_data;
                access_fault = ram_fault;

            end

            else if (gpio_sel) begin

                read_data    = gpio_data;
                access_fault = gpio_fault;

            end
            
            else if (uart_sel) begin

                read_data    = uart_data;
                access_fault = uart_fault;

            end
            
            // NEW LAB 9D PERIPHERAL
            else if (counter_sel) begin
    
                read_data    = counter_data;
                access_fault = counter_fault;
    
            end
            
            else begin

                // No device exists at address
                access_fault = 1'b1;

            end

        end

    end

endmodule
