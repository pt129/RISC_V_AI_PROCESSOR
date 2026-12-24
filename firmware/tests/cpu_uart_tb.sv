`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/11/2026 09:31:01 PM
// Design Name: 
// Module Name: cpu_uart_tb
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


module cpu_uart_tb;

    // =====================================================
    // Parameters
    // =====================================================

    localparam integer CLK_FREQ = 50_000_000;
    localparam integer BAUD_RATE = 115200;
    localparam integer CLK_PERIOD = 20;

    localparam integer CLKS_PER_BIT = CLK_FREQ / BAUD_RATE;
    localparam integer BIT_TIME = CLKS_PER_BIT * CLK_PERIOD;

    // =====================================================
    // Signals
    // =====================================================

    logic clk;
    logic reset;

    logic [15:0] sw;
    logic [15:0] led;

    logic uart_rx;
    logic uart_tx;

    logic [31:0] debug_pc;
    logic [31:0] debug_instr;
    logic [31:0] debug_result;
    logic debug_illegal;

    logic [7:0] rx_byte;

    string rx_buffer;
    byte unsigned uart_rx_queue[$];
    // =====================================================
    // Device Under Test
    // =====================================================

    cpu dut (
        .clk(clk),
        .reset(reset),
        .sw(sw),
        .led(led),
        .uart_rx(uart_rx),
        .uart_tx(uart_tx),

        .debug_pc(debug_pc),
        .debug_instr(debug_instr),
        .debug_result(debug_result),
        .debug_illegal(debug_illegal)
    );

    // =====================================================
    // 50 MHz Clock Generation
    // =====================================================

    initial clk = 0;

    always #(CLK_PERIOD / 2) clk = ~clk;

    task automatic uart_receive_byte(
        output byte unsigned value
    );
    
        while (uart_rx_queue.size() == 0)
            @(posedge clk);
    
        value = uart_rx_queue.pop_front();
    
    endtask

    task automatic uart_expect_byte(
        input byte unsigned expected
    );
    
        byte unsigned received;
    
        uart_receive_byte(received);
    
        if (received !== expected) begin
    
            $fatal(
                1,
                "UART BYTE FAIL: RX=%02h EXPECTED=%02h",
                received,
                expected
            );
    
        end
    
    endtask

    task automatic uart_wait_ready;

        byte unsigned received;
    
        do begin
    
            uart_receive_byte(received);
    
        end while (received != 8'hA5);
    
        $display("PASS: FPGA READY");
    
    endtask
    
    
    
    // =====================================================
    // UART Send Byte
    // =====================================================

    task automatic uart_send_byte(
        input logic [7:0] data
    );

        integer i;

        begin

            // Start bit
            uart_rx = 1'b0;
            #(BIT_TIME);

            // Data bits: LSB first
            for (i = 0; i < 8; i = i + 1) begin
                uart_rx = data[i];
                #(BIT_TIME);
            end

            // Stop bit
            uart_rx = 1'b1;
            #(BIT_TIME);

        end

    endtask
    
    task automatic uart_receive_uint32(
        output logic [31:0] value
    );
    
        byte unsigned received;
    
        value = 32'h00000000;
    
        for (int i = 0; i < 4; i++) begin
    
            uart_receive_byte(received);
    
            value[i*8 +: 8] = received;
    
        end
    
    endtask
    
    task automatic uart_send_with_ack(
            input byte unsigned value
        );
        
            uart_send_byte(value);
        
            uart_expect_byte(8'h06);
        
        endtask
        
        task automatic uart_test;
    
        logic [31:0] result;
        logic [31:0] cycles;
    
        $display("=================================");
        $display("vector - BINARY VECTOR TEST");
        $display("=================================");
    
    
        // Test 1: Valid signed vectors
    
        uart_send_byte(8'h76);
    
        uart_wait_ready();
    
    
        // Vector length = 4
    
        uart_send_with_ack(8'h04);
    
    
        // Vector A = [1, -2, 3, 4]
    
        uart_send_with_ack(8'h01);
        uart_send_with_ack(8'hFE);
        uart_send_with_ack(8'h03);
        uart_send_with_ack(8'h04);
    
    
        // Vector B = [5, 6, -7, 8]
    
        uart_send_with_ack(8'h05);
        uart_send_with_ack(8'h06);
        uart_send_with_ack(8'hF9);
        uart_send_with_ack(8'h08);
    
    
        // Receive completion marker
    
        uart_expect_byte(8'h5A);
    
    
        // Receive result and cycle count
    
        uart_receive_uint32(result);
        uart_receive_uint32(cycles);
    
        $display("RESULT = %0d", $signed(result));
        $display("CYCLES = %0d", cycles);
    
    
        if (result !== 32'd4)
            $fatal(1, "DOT PRODUCT FAILED");
    
        if ((^cycles === 1'bx) || (cycles == 0))
            $fatal(1, "CYCLE COUNTER FAILED");
    
        $display("PASS: SIGNED DOT PRODUCT");
    
    
        // Allow firmware to return to command mode
    
        #1000000;
    
    
        // Test 2: Invalid vector length
    
        uart_send_byte(8'h76);
    
        uart_wait_ready();
    
        uart_send_byte(8'h00);
    
        uart_expect_byte(8'hE1);
    
        $display("PASS: INVALID LENGTH REJECTED");
    
    
        // Allow firmware to return to command mode
    
        #1000000;
    
    
        // Test 3: Negative result
    
        uart_send_byte(8'h76);
    
        uart_wait_ready();
    
        uart_send_with_ack(8'h01);
    
        // A = -128, B = 127
    
        uart_send_with_ack(8'h80);
        uart_send_with_ack(8'h7F);
    
        uart_expect_byte(8'h5A);
    
        uart_receive_uint32(result);
        uart_receive_uint32(cycles);
    
        if (result !== 32'hFFFFC080)
            $fatal(1, "NEGATIVE DOT PRODUCT FAILED");
    
        $display("PASS: NEGATIVE DOT PRODUCT");
    
        $display("=================================");
        $display("vector SIMULATION PASSED");
        $display("=================================");
    
    endtask
    

    // =====================================================
    // UART Receive Byte
    // =====================================================

    task automatic uart_receive_byte(
        output logic [7:0] data
    );

        integer i;

        begin

            // Wait for start bit
            @(negedge uart_tx);

            // Move to middle of start bit
            #(BIT_TIME / 2);

            if (uart_tx !== 1'b0)
                $fatal(1, "Invalid UART start bit");

            // Read eight data bits
            for (i = 0; i < 8; i = i + 1) begin
                #(BIT_TIME);
                data[i] = uart_tx;
            end

            // Check stop bit
            #(BIT_TIME);

            if (uart_tx !== 1'b1)
                $fatal(1, "Invalid UART stop bit");

        end

    endtask

    // =====================================================
    // Continuous UART Monitor
    // =====================================================

    initial begin

        rx_search_index = 0;
        rx_buffer = "";

        wait(reset === 1'b1);
        wait(reset === 1'b0);

        forever begin

            uart_receive_byte(rx_byte);

            // Print UART character to simulation console
            $write("%c", rx_byte);

            // Save character for automated checking
            rx_buffer = {
                rx_buffer,
                $sformatf("%c", rx_byte)
            };

        end

    end

    // =====================================================
    // Check Whether String Exists
    // =====================================================

    function automatic bit contains_string(
        input string source,
        input string target
    );

        integer i;

        begin

            contains_string = 0;

            for (
                i = 0;
                i <= source.len() - target.len();
                i = i + 1
            ) begin

                if (
                    source.substr(
                        i,
                        i + target.len() - 1
                    ) == target
                ) begin

                    contains_string = 1;

                end

            end

        end

    endfunction

    // =====================================================
    // Wait for Expected UART Output
    // =====================================================

    integer rx_search_index = 0;

    task automatic expect_string(
        input string expected
    );
    
        integer timeout_counter;
        integer expected_len;
        integer i;
        integer j;
    
        bit found;
        bit match_ok;
    
        begin
    
            timeout_counter = 0;
            expected_len = expected.len();
            found = 0;
    
            if (expected_len == 0)
                $fatal(1, "Empty expected string");
    
            // Handle a cleared receive buffer
            if (rx_search_index > rx_buffer.len())
                rx_search_index = 0;
    
            i = rx_search_index;
    
            while (!found) begin
    
                // Search only previously unconsumed data
                while ((i + expected_len <= rx_buffer.len())
                       && !found) begin
    
                    match_ok = 1;
    
                    for (j = 0; j < expected_len; j++) begin
    
                        if (rx_buffer[i+j] != expected[j])
                            match_ok = 0;
    
                    end
    
                    if (match_ok) begin
    
                        found = 1;
    
                        // Advance beyond the matched string
                        rx_search_index = i + expected_len;
    
                    end
                    else begin
    
                        i = i + 1;
    
                    end
    
                end
    
                if (!found) begin
    
                    #1000;
    
                    timeout_counter = timeout_counter + 1;
    
                    if (timeout_counter >= 500_000) begin
    
                        $display("\n================================");
                        $display("UART STRING TIMEOUT");
                        $display("================================");
    
                        $display("Expected: %s", expected);
    
                        $display("Search index: %0d",
                                 rx_search_index);
    
                        $display("Buffer length: %0d",
                                 rx_buffer.len());
    
                        $display("Received buffer:");
                        $display("%s", rx_buffer);
    
                        $fatal(1,
                            "TIMEOUT: Expected '%s'",
                            expected
                        );
    
                    end
    
                end
    
            end
    
            $display("\n[PASS] Received: %s", expected);
    
        end
    
    endtask

    // =====================================================
    // Send Command
    // =====================================================

    task automatic send_command(
        input logic [7:0] command
    );

        begin
            
            rx_search_index = 0;
            rx_buffer = "";

            $display(
                "\n[TEST] Sending command: %c",
                command
            );

            uart_send_byte(command);

        end

    endtask

    // =====================================================
    // Illegal Instruction Monitor
    // =====================================================

    always @(posedge clk) begin

        if (reset === 1'b0) begin

            if (debug_illegal === 1'b1) begin

                $fatal(
                    1,
                    "Illegal instruction: PC=%h INSTR=%h",
                    debug_pc,
                    debug_instr
                );

            end

        end

    end

    // =====================================================
    // Main Test Sequence
    // =====================================================

    initial begin

        reset = 1'b1;
        uart_rx = 1'b1;
        sw = 16'h1234;

        // Reset processor
        repeat (20) @(posedge clk);

        @(negedge clk);
        reset = 1'b0;

        $display("=================================");
        $display("vector - FULL SOC REGRESSION TEST");
        $display("CPU Frequency : %0d Hz", CLK_FREQ);
        $display("UART Baud Rate: %0d", BAUD_RATE);
        $display("CLKS_PER_BIT  : %0d", CLKS_PER_BIT);
        $display("=================================");

        // -------------------------------------------------
        // TEST 1: C Firmware Startup
        // -------------------------------------------------

        expect_string("RISC-V SYSTEM READY");

        expect_string("h - Show help");

        #(5000000);

        $display("\n[PASS] C firmware startup");

        // -------------------------------------------------
        // TEST 2: Turn LEDs ON
        // -------------------------------------------------

        send_command("1");

        expect_string("LEDs ON");

        if (led !== 16'hFFFF)
            $fatal(
                1,
                "LED ON failed: LED=%h",
                led
            );

        $display("[PASS] LED = %h", led);

        #(BIT_TIME * 10);

        // -------------------------------------------------
        // TEST 3: Turn LEDs OFF
        // -------------------------------------------------

        send_command("0");

        expect_string("LEDs OFF");

        if (led !== 16'h0000)
            $fatal(
                1,
                "LED OFF failed: LED=%h",
                led
            );

        $display("[PASS] LED = %h", led);

        #(BIT_TIME * 10);

        // -------------------------------------------------
        // TEST 4: Read Switches
        // -------------------------------------------------

        sw = 16'h1234;

        repeat (10) @(posedge clk);

        send_command("s");

        expect_string("Switches = 0x00001234");

        #(BIT_TIME * 10);

        // -------------------------------------------------
        // TEST 5: Read Different Switch Value
        // -------------------------------------------------

        sw = 16'hABCD;

        repeat (10) @(posedge clk);

        send_command("s");

        expect_string("Switches = 0x0000ABCD");

        #(BIT_TIME * 10);

        // -------------------------------------------------
        // TEST 6: Saved Pattern
        // -------------------------------------------------

        send_command("p");

        expect_string("Pattern = 0x0000000F");

        #(BIT_TIME * 10);

        // -------------------------------------------------
        // TEST 7: Command Counter
        // -------------------------------------------------

        send_command("c");

        expect_string("Commands = 0x00000006");

        #(BIT_TIME * 10);

        // -------------------------------------------------
        // TEST 8: Help Menu
        // -------------------------------------------------

        send_command("h");

        expect_string("Commands:");
        expect_string("1 - Turn LEDs on");
        expect_string("0 - Turn LEDs off");
        expect_string("s - Read switches");
        expect_string("p - Display saved pattern");
        expect_string("c - Print command count");
        expect_string("h - Show help");

        #(BIT_TIME * 20);

        // -------------------------------------------------
        // TEST 9: Invalid Command
        // -------------------------------------------------

        send_command("x");

        expect_string("Unknown command");

        #(BIT_TIME * 10);




        // ====================================
        // compute - COMPUTATION TESTS
        // ====================================

        $display("\n================================");
        $display("compute COMPUTATION TESTS");
        $display("================================");


        // TEST 1: Signed multiplication
        
        $display("\n[TEST] Signed multiplication");
        
        uart_send_byte(8'h6D);  // 'm'
        
        expect_string("Multiply = 0xFFFFFFA5");
        
        #200000;
        
        
        // TEST 2: Multiply accumulate
        
        $display("\n[TEST] MAC operation");
        
        uart_send_byte(8'h61);  // 'a'
        
        expect_string("MAC = 0x00000016");
        
        #200000;
        
        
        // TEST 3: Dot product
        
        $display("\n[TEST] Vector dot product");
        
        uart_send_byte(8'h64);  // 'd'
        
        expect_string("Dot product = 0x00000005");
        
        #200000;
        
        
        // TEST 4: Matrix multiplication
        
        $display("\n[TEST] Matrix multiplication");
        
        uart_send_byte(8'h4D);  // 'M'
        
        expect_string("Matrix result:");
        
        expect_string("0x00000013");
        
        expect_string("0xFFFFFFEA");
        
        expect_string("0x0000002B");
        
        expect_string("0xFFFFFFCE");
        
        #200000;
        
        
        // TEST 5: Automatic self-test
        
        $display("\n[TEST] Arithmetic self-test");
        
        uart_send_byte(8'h74);  // 't'
        
        expect_string("ALL COMPUTE TESTS PASSED");
        
        #200000;
        
        
        // ====================================
        // RISC-V SYSTEM READY TESTS
        // ====================================
        
        $display("\n================================");
        $display("counter PERFORMANCE TESTS");
        $display("================================");
        
        
        // TEST 1: Read the cycle counter
        
        $display("\n[TEST] Read cycle counter");
        
        uart_send_byte(8'h72);  // 'r'
        
        expect_string("Cycles = 0x");
        
        // Wait for hexadecimal digits and CR/LF
        
        #2000000;
        
        
        // TEST 2: Run all benchmarks
        
        $display("\n[TEST] Run benchmarks");
        
        uart_send_byte(8'h62);  // 'b'
        
        expect_string("BENCHMARK START");
        
        expect_string("REPEAT=0x00000064");
        
        expect_string("OVERHEAD CYCLES=");
        
        expect_string("RESULT=0x00000000");
        
        
        expect_string("MULTIPLY CYCLES=");
        
        expect_string("RESULT=0xFFFFFFA5");
        
        
        expect_string("MAC CYCLES=");
        
        expect_string("RESULT=0x00000016");
        
        
        expect_string("DOT CYCLES=");
        
        expect_string("RESULT=0x00000005");
        
        
        expect_string("MATRIX CYCLES=");
        
        expect_string("RESULT=0x00000013");
        
        
        expect_string("BENCHMARK END");
        
        #200000;
        
        
        $display("\n================================");
        $display("ALL counter TESTS PASSED");
        $display("================================");
        
        // ====================================
    // RV32I MATRIX PROCESSOR
    // ====================================
    
    $display("\n================================");
    $display("STARTING vector");
    $display("================================");
    
    
    // Allow previous UART transmission to finish
    
    #2000000;
    
    
    // Execute vector test sequence
    
    uart_test();
    
    // ====================================
    // driver - HARDWARE MATRIX TEST
    // ====================================
    
    $display("\n================================");
    
    $display("driver - CPU MATRIX ACCELERATOR");
    
    $display("================================");
    
    
    // Execute twice to test repeat operation
    
    repeat (2) begin
    
        // Allow previous UART activity to finish
    
        #2000000;
    
    
        // Send 'g' command
    
        uart_send_byte(8'h67);
    
    
        // Verify computation starts
    
        expect_string("MATRIX START");
    
    
        // Verify first row
    
        expect_string(
            "00000013 FFFFFFEA 00000001 00000002"
        );
    
    
        // Verify second row
    
        expect_string(
            "0000002B FFFFFFCE 00000003 00000004"
        );
    
    
        // Verify third row
    
        expect_string(
            "FFFFFFFB 00000006 FFFFFFFF 00000000"
        );
    
    
        // Verify fourth row
    
        expect_string(
            "00000007 FFFFFFF8 00000000 00000001"
        );
    
    
        // Verify performance reporting
    
        expect_string("CMD_POLL=0x");
    
        expect_string("TOTAL=0x");
    
    
        // Verify final result
    
        expect_string("MATRIX PASS");
    
    end
    
    
    $display("================================");
    
    $display("driver CPU MATRIX TEST PASSED");
    
    $display("================================");
    
    begin : matrix_benchmark_test
        logic [7:0] packet [0:141];
        logic [31:0] sw_count, poll_count, hw_count;
        logic [7:0] got;
        #(BIT_TIME * 50);
        uart_rx_queue.delete();
        
        $display("\n================================");
        $display("matrix BENCHMARK TEST");
        $display("================================");
    
        $display("RX queue size = %0d",
                 uart_rx_queue.size());
        // K=1. A = [-128, -128, -128, -128], B = [1, 1, 1, 1].
        for (int i=0; i<10; i++) begin
            if (i == 0) uart_send_byte(8'h65);
            else if (i == 1 || i >= 6) uart_send_byte(8'h01);
            else uart_send_byte(8'h80);
            while (uart_rx_queue.size() == 0) @(posedge clk);
            got = uart_rx_queue.pop_front();
            if (got !== ((i == 0) ? 8'hA6 : 8'h06))
                $fatal(1, "matrix ACK %0d got %h", i, got);
        end
        for (int i=0; i<142; i++) begin
            while (uart_rx_queue.size() == 0) @(posedge clk);
            packet[i] = uart_rx_queue.pop_front();
            if (i == 0 && packet[i] !== 8'h5B) $fatal(1,"Bad marker");
            if (i == 69 && packet[i] !== 0) $fatal(1,"Driver error %h",packet[i]);
        end
        for (int i=0; i<64; i++) begin
            if (packet[5+i] !== ((i%4==0) ? 8'h80 : 8'hFF) ||
                packet[78+i] !== ((i%4==0) ? 8'h80 : 8'hFF))
                $fatal(1,"matrix mismatch at byte %0d",i);
        end
        sw_count = {packet[4],packet[3],packet[2],packet[1]};
        poll_count = {packet[73],packet[72],packet[71],packet[70]};
        hw_count = {packet[77],packet[76],packet[75],packet[74]};
        if ($isunknown({sw_count,poll_count,hw_count}) ||
            sw_count == 0 || poll_count == 0 || hw_count < poll_count)
            $fatal(1,"Invalid matrix counters");
        $display("PASS matrix K=1 SW=%0d POLL=%0d HW=%0d",sw_count,poll_count,hw_count);
    end

    // ====================================
    // FINAL TEST SUMMARY
    // ====================================
    
    $display("\n================================");
    $display("ALL GPIO TESTS PASSED");
    $display("ALL compute TESTS PASSED");
    $display("ALL counter TESTS PASSED");
    $display("ALL vector TESTS PASSED");
    $display("================================");
    
    $finish;
    
    end

    always @(posedge clk) begin
    
        if (!reset &&
            dut.mem_read &&
            dut.alu_result == 32'h30000100) begin
    
            if (dut.access_fault !== 1'b0)
    
                $fatal(1,
                    "Cycle counter access fault");
    
            if ($isunknown(dut.mem_data))
    
                $fatal(1,
                    "Invalid cycle counter data");
    
        end
    
    end

    initial begin : uart_binary_monitor

        byte unsigned rx_value;
    
        forever begin
    
            // Wait for UART start bit
            @(negedge uart_tx);
    
            #(BIT_TIME / 2);
    
            if (uart_tx === 1'b0) begin
    
                rx_value = 8'h00;
    
                // Receive 8 bits, LSB first
                for (int i = 0; i < 8; i++) begin
    
                    #(BIT_TIME);
    
                    rx_value[i] = uart_tx;
    
                end
    
                // Check stop bit
                #(BIT_TIME);
    
                if (uart_tx !== 1'b1)
                    $fatal(1, "UART STOP BIT ERROR");
    
                uart_rx_queue.push_back(rx_value);
    
            end
        end
    end
    
    
    // =====================================================
    // Global Simulation Timeout: 500 ms
    // =====================================================

    initial begin

        #500000000;

        $fatal(
            1,
            "matrix SIMULATION TIMEOUT"
        );

    end
    
    
    
    
    
    integer debug_count = 0;

    always @(posedge clk) begin
        if (!reset) begin

            if (dut.mem_read &&
                dut.alu_result == 32'h30000004 &&
                debug_count < 20) begin

                $display(
                    "PC=%08h STATUS=%08h BUSY=%b RX_READY=%b FAULT=%b",
                    dut.curr_pc,
                    dut.bus_inst.legacy.uart_data,
                    dut.bus_inst.legacy.uart_inst.tx_busy,
                    dut.bus_inst.legacy.uart_inst.rx_ready,
                    dut.access_fault
                );

                debug_count = debug_count + 1;

            end

//           if (dut.bus_inst.legacy.uart_inst.tx_start) begin

//                $display(
//                    "UART TX START: DATA=%02h CHAR=%c",
//                    dut.rs2_data[7:0],
//                    dut.rs2_data[7:0]
//                );

//           end

         end
    end
endmodule

     
    