`timescale 1ns/1ps
module mac_int8 (
    input  logic clk,
    input  logic reset,
    input  logic clear,
    input  logic valid,
    input  logic signed [7:0] a, b,
    output logic signed [31:0] acc
);
    (* use_dsp = "yes" *)
    logic signed [15:0] product;
    
    logic signed [31:0] product_ext;

    assign product = a * b;
    assign product_ext = {{16{product[15]}}, product};

    // Synchronous reset/clear discard any input pair on that edge.
    always_ff @(posedge clk) begin
        if (reset || clear)
            acc <= 32'sd0;
        else if (valid)
            acc <= acc + product_ext;
    end
endmodule
