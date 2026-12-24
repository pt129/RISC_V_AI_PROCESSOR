`timescale 1ns/1ps
// Single-cycle bus. Read data and faults are combinational. Writes commit on rising edges.
module matrix_mmio (
    input logic clk, reset, mem_read, mem_write,
    input logic [31:0] addr, write_data,
    input logic [2:0] f3,
    output logic [31:0] read_data,
    output logic access_fault
);
    logic busy, done, error, start, load;
    logic [6:0] length;
    logic signed [31:0] result;

    // Full-width check prevents values such as 257 from becoming K=1.
    assign length = (write_data <= 32'd64) ? write_data[6:0] : 7'd0;
    matmul4 engine (
        .clk(clk), .reset(reset), .load(load), .bank(addr[9]),
        .addr(addr[7:2]), .data_in(write_data), .start(start), .length(length),
        .busy(busy), .done(done), .error(error),
        .result_sel(addr[5:2]), .result(result)
    );

    always_comb begin
        access_fault = 0;
        read_data = 0;
        start = 0;
        load = 0;
        if (!reset && (mem_read || mem_write)) begin
            if ((mem_read && mem_write) || addr[31:12] != 20'h40000 ||
                addr[1:0] != 0 || f3 != 3'b010)
                access_fault = 1;
            else if (mem_read) begin
                if (addr[11:0] == 12'h004)
                    read_data = {29'b0, error, done, busy};
                else if (addr[11:6] == 6'h0c) // 300..33c
                    read_data = result;
                else
                    access_fault = 1;
            end else if (busy)
                access_fault = 1;
            else if (addr[11:0] == 12'h000)
                start = 1;
            else if (addr[11:8] == 4'h1 || addr[11:8] == 4'h2)
                load = 1;
            else
                access_fault = 1;
        end
    end
endmodule
