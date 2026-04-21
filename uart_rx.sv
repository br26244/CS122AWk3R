

`include "clock_mul.sv"

module uart_rx (
    input clk,
    input rx,
    output reg rx_ready,
    output reg [7:0] rx_data
);

parameter SRC_FREQ = 76800;
parameter BAUDRATE = 9600;

// STATES: State of the state machine
localparam DATA_BITS = 8;
localparam
    INIT = 0,
    IDLE = 1,
    RX_DATA = 2,
    STOP = 3;

// CLOCK MULTIPLIER: Instantiate the clock multiplier
wire uart_clk;
clock_mul #(
    .SRC_FREQ(SRC_FREQ),
    .OUT_FREQ(BAUDRATE)
) 
clk_mul_inst (
    .src_clk(clk),
    .out_clk(uart_clk)
);

// CROSS CLOCK DOMAIN: The rx_ready flag should only be set 1 one for one source
// clock cycle. Use the cross clock domain technique discussed in class to handle this.

reg rx_done = 1'b0;
reg rx_done_prev = 1'b0;

always @(posedge clk) begin
    rx_done_prev <= rx_done;
    rx_ready <= rx_done & ~rx_done_prev;
end

// STATE MACHINE: Use the UART clock to drive that state machine that receves a byte from the rx signal
integer state = INIT;
integer bit_count = 0;
reg [7:0] rx_data_reg = 8'b0;

always @(posedge uart_clk) begin
    case (state)
        INIT: begin
            rx_done   <= 1'b0;
            bit_count <= 0;
            state     <= IDLE;
        end

        IDLE: begin
            rx_done <= 1'b0;
            if (rx == 1'b0) begin
                bit_count <= 0;
                state     <= RX_DATA;
            end
        end

        RX_DATA: begin
            if (bit_count < DATA_BITS) begin
                rx_data_reg[bit_count] <= rx;
                bit_count              <= bit_count + 1;
            end else begin
                rx_data <= rx_data_reg;
                state   <= STOP;
            end
        end

        STOP: begin
            rx_done <= 1'b1;
            state   <= IDLE;
        end
    endcase
end

endmodule

