`timescale 1ns/1ps
// Optional Lab 13B adapter. Existing bus.sv remains unmodified.
module soc_bus (
    input logic clk, reset, mem_read, mem_write,
    input logic [31:0] addr, write_data,
    input logic [2:0] f3,
    input logic [15:0] sw,
    output logic [15:0] led,
    input logic uart_rx,
    output logic uart_tx,
    output logic [31:0] read_data,
    output logic access_fault
);
    logic sel, old_fault, matrix_fault;
    logic [31:0] old_data, matrix_data;
    assign sel = (addr[31:12] == 20'h40000);
    bus legacy (
        .clk(clk), .reset(reset), .addr(addr), .write_data(write_data), .f3(f3),
        .mem_read(mem_read && !sel), .mem_write(mem_write && !sel),
        .sw(sw), .led(led), .uart_rx(uart_rx), .uart_tx(uart_tx),
        .read_data(old_data), .access_fault(old_fault)
    );
    matrix_mmio matrix (
        .clk(clk), .reset(reset), .addr(addr), .write_data(write_data), .f3(f3),
        .mem_read(mem_read && sel), .mem_write(mem_write && sel),
        .read_data(matrix_data), .access_fault(matrix_fault)
    );
    assign read_data = sel ? matrix_data : old_data;
    assign access_fault = sel ? matrix_fault : old_fault;
endmodule
