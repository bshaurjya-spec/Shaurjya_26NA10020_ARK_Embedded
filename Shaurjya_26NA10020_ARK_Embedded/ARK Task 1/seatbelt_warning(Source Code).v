`timescale 1ns/1ps

module seatbelt_warning #(
    parameter integer TIMEOUT_CYCLES = 5
)(
    input  wire       clk,
    input  wire       reset,          // Active-high synchronous reset
    input  wire       ignition,
    input  wire       belt_fastened,
    input  wire       vehicle_moving,
    output reg        warning_led,
    output reg        buzzer
);

    localparam [1:0] IDLE           = 2'd0,
                     LED_WARNING    = 2'd1,
                     LED_AND_BUZZER = 2'd2;

    reg [1:0] state, next_state;
    reg [7:0] timer_cnt;

    // Sequential state and timer logic
    always @(posedge clk) begin
        if (reset || !ignition) begin
            state     <= IDLE;
            timer_cnt <= 8'd0;
        end else begin
            state <= next_state;

            if (state == LED_WARNING && !belt_fastened) begin
                if (timer_cnt < TIMEOUT_CYCLES)
                    timer_cnt <= timer_cnt + 8'd1;
            end else begin
                timer_cnt <= 8'd0;
            end
        end
    end

    // Next-state combinational logic
    always @(*) begin
        next_state = state;

        if (reset || !ignition) begin
            next_state = IDLE;
        end else begin
            case (state)
                IDLE: begin
                    if (ignition && !belt_fastened)
                        next_state = LED_WARNING;
                end

                LED_WARNING: begin
                    if (belt_fastened)
                        next_state = IDLE;
                    else if (vehicle_moving || (timer_cnt >= TIMEOUT_CYCLES))
                        next_state = LED_AND_BUZZER;
                end

                LED_AND_BUZZER: begin
                    if (belt_fastened)
                        next_state = IDLE;
                end

                default: begin
                    next_state = IDLE;
                end
            endcase
        end
    end

    // Moore output logic
    always @(*) begin
        warning_led = 1'b0;
        buzzer      = 1'b0;

        case (state)
            IDLE: begin
                warning_led = 1'b0;
                buzzer      = 1'b0;
            end
            LED_WARNING: begin
                warning_led = 1'b1;
                buzzer      = 1'b0;
            end
            LED_AND_BUZZER: begin
                warning_led = 1'b1;
                buzzer      = 1'b1;
            end
        endcase
    end

endmodule