`timescale 1ns/1ps

module tb_ripple_carry_adder_8bit;

    reg  [7:0] a;
    reg  [7:0] b;
    reg        cin;
    wire [7:0] sum;
    wire       cout;

    reg  [8:0] expected;
    integer    i;
    integer    errors;

    // Instantiate DUT
    ripple_carry_adder_8bit uut (
        .a(a),
        .b(b),
        .cin(cin),
        .sum(sum),
        .cout(cout)
    );

    // Dump waveforms for GTKWave
    initial begin
        $dumpfile("rca8.vcd");
        $dumpvars(0, tb_ripple_carry_adder_8bit);
    end

    // Task to apply one test vector and check the result
    task apply_and_check;
        input [7:0] ta;
        input [7:0] tb;
        input       tcin;
        begin
            a   = ta;
            b   = tb;
            cin = tcin;
            #10; // Wait for combinational propagation

            expected = {1'b0, ta} + {1'b0, tb} + tcin;
            if ({cout, sum} !== expected) begin
                $display("FAIL | a=%3d b=%3d cin=%b | got={%b,%3d} exp={%b,%3d}",
                         ta, tb, tcin, cout, sum, expected[8], expected[7:0]);
                errors = errors + 1;
            end else begin
                $display("PASS | a=%3d b=%3d cin=%b | sum=%3d cout=%b",
                         ta, tb, tcin, sum, cout);
            end
        end
    endtask

    initial begin
        errors = 0;

        $display("--- Directed Test Cases ---");
        apply_and_check(8'd0,   8'd0,   1'b0); // 0 + 0
        apply_and_check(8'd0,   8'd0,   1'b1); // 0 + 0 + cin
        apply_and_check(8'd255, 8'd1,   1'b0); // 255 + 1 full carry ripple
        apply_and_check(8'd255, 8'd0,   1'b1); // 255 + 0 + cin full carry ripple
        apply_and_check(8'd255, 8'd255, 1'b1); // Max + Max + cin
        apply_and_check(8'd127, 8'd1,   1'b0); // Carry across bit 6 -> bit 7
        apply_and_check(8'd170, 8'd85,  1'b0); // 10101010 + 01010101 = 255
        apply_and_check(8'd170, 8'd85,  1'b1); // 10101010 + 01010101 + 1 = 256

        $display("--- Random Test Cases ---");
        for (i = 0; i < 10; i = i + 1) begin
            apply_and_check($random, $random, $random & 1'b1);
        end

        if (errors == 0)
            $display("ALL TESTS PASSED (0 errors).");
        else
            $display("TESTBENCH FINISHED WITH %0d ERROR(S).", errors);

        $finish;
    end

endmodule