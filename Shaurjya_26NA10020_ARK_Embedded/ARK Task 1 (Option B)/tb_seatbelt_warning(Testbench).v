`timescale 1ns/1ps

module tb_seatbelt_warning;

    // Procedural drivers
    reg        clk_drv;
    reg        reset_drv;
    reg        ignition_drv;
    reg        belt_fastened_drv;
    reg        vehicle_moving_drv;

    // Wires connected to DUT ports
    wire       clk            = clk_drv;
    wire       reset          = reset_drv;
    wire       ignition       = ignition_drv;
    wire       belt_fastened  = belt_fastened_drv;
    wire       vehicle_moving = vehicle_moving_drv;

    wire       warning_led;
    wire       buzzer;

    seatbelt_warning #(.TIMEOUT_CYCLES(5)) uut (
        .clk(clk),
        .reset(reset),
        .ignition(ignition),
        .belt_fastened(belt_fastened),
        .vehicle_moving(vehicle_moving),
        .warning_led(warning_led),
        .buzzer(buzzer)
    );

    // Clock generator (10 ns period)
    initial begin
        clk_drv = 1'b0;
        forever #5 clk_drv = ~clk_drv;
    end

    // Dump waveforms for GTKWave
    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_seatbelt_warning);
    end

    // Console trace
    initial begin
        $display("Time(ps) | rst ign belt mov | state | cnt | led buz");
        $monitor("%8t |  %b   %b    %b   %b  |   %0d   |  %0d  |  %b   %b",
                 $time, reset, ignition, belt_fastened, vehicle_moving,
                 uut.state, uut.timer_cnt, warning_led, buzzer);
    end

    // Stimulus for all 4 required test cases
    initial begin
        reset_drv          = 1'b1;
        ignition_drv       = 1'b0;
        belt_fastened_drv  = 1'b0;
        vehicle_moving_drv = 1'b0;

        repeat (2) @(posedge clk);
        reset_drv = 1'b0;
        @(posedge clk);

        // Case 1: Belt fastened before timeout
        ignition_drv = 1'b1;
        repeat (2) @(posedge clk);
        belt_fastened_drv = 1'b1;
        repeat (3) @(posedge clk);
        belt_fastened_drv = 1'b0;
        ignition_drv      = 1'b0;
        repeat (2) @(posedge clk);

        // Case 2: Belt never fastened (reaches timeout)
        ignition_drv = 1'b1;
        repeat (8) @(posedge clk);
        ignition_drv = 1'b0;
        repeat (2) @(posedge clk);

        // Case 3: Vehicle moves with belt unfastened, then belt fastened
        ignition_drv = 1'b1;
        repeat (2) @(posedge clk);
        vehicle_moving_drv = 1'b1;
        repeat (4) @(posedge clk);
        belt_fastened_drv = 1'b1;
        repeat (2) @(posedge clk);
        vehicle_moving_drv = 1'b0;
        belt_fastened_drv  = 1'b0;
        ignition_drv       = 1'b0;
        repeat (2) @(posedge clk);

        // Case 4: Ignition turned off midway
        ignition_drv = 1'b1;
        repeat (3) @(posedge clk);
        ignition_drv = 1'b0;
        repeat (3) @(posedge clk);

        $finish;
    end

endmodule