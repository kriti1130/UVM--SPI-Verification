
module spi_master #(
    parameter CLK_DIV = 4
)(
    input  logic       clk,
    input  logic       rst_n,
    input  logic       start,
    input  logic [7:0] tx_data,
    input  logic       miso,

    output logic [7:0] rx_data,
    output logic       busy,
    output logic       done,
    output logic       sclk,
    output logic       mosi,
    output logic       cs_n
);

    // FSM State Declaration
    typedef enum logic [1:0] {
        IDLE     = 2'd0,
        CS_SETUP = 2'd1,
        TRANSFER = 2'd2,
        DONE     = 2'd3
    } state_t;

    state_t present_state, next_state;

    // Internal Registers
    logic [7:0] tx_reg, rx_reg;
    logic [3:0] bit_counter;

    logic [$clog2(CLK_DIV)-1:0] clk_div_counter;
    logic toggle;

    assign toggle = (clk_div_counter == CLK_DIV - 1);

    // Next State Logic
    always_comb 
      begin
        next_state = present_state;
        case (present_state)

            IDLE:
                if (start)
                    next_state = CS_SETUP;

            CS_SETUP:
                if (toggle)
                    next_state = TRANSFER;

            TRANSFER:
                if (toggle && sclk == 1'b1 &&
                    bit_counter == 8)
                    next_state = DONE;

            DONE:
                next_state = IDLE;

            default:
                next_state = IDLE;
          
        endcase
    end

    // State Register
    always_ff @(posedge clk or negedge rst_n) 
      begin
        if (!rst_n)
            present_state <= IDLE;
        else
            present_state <= next_state;
    end

    // Clock Divider
    always_ff @(posedge clk or negedge rst_n) 
      begin
        if (!rst_n)
            clk_div_counter <= '0;

        else if (present_state == CS_SETUP || present_state == TRANSFER) begin

            if (toggle)
                clk_div_counter <= '0;
            else
                clk_div_counter <= clk_div_counter + 1'b1;
        end
        else
            clk_div_counter <= '0;
    end

    // SPI Clock Generation
    // CPOL = 0, CPHA = 0
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            sclk <= 1'b0;

        else if (present_state != TRANSFER)
            sclk <= 1'b0;

        else if (toggle)
            sclk <= ~sclk;
    end

    // Bit Counter
    always_ff @(posedge clk or negedge rst_n) 
      begin
        if (!rst_n)
            bit_counter <= '0;

        else if (present_state == IDLE && start)
            bit_counter <= '0;

        else if (present_state == TRANSFER && toggle && sclk == 1'b0 && bit_counter < 8)
            bit_counter <= bit_counter + 1'b1;
    end

    // TX Shift Register
    // MSB-first transmission
    always_ff @(posedge clk or negedge rst_n) 
      begin
        if (!rst_n)
            tx_reg <= '0;

        else if (present_state == IDLE && start)
            tx_reg <= tx_data;

        else if (present_state == TRANSFER && toggle && sclk == 1'b1 && bit_counter < 8)
            tx_reg <= {tx_reg[6:0], 1'b0};
    end

    // RX Shift Register
    always_ff @(posedge clk or negedge rst_n) 
      begin
        if (!rst_n)
            rx_reg <= '0;

        else if (present_state == IDLE && start)
            rx_reg <= '0;

        else if (present_state == TRANSFER && toggle && sclk == 1'b0 && bit_counter < 8)
            rx_reg <= {rx_reg[6:0], miso};
    end

    // Output Assignments
    assign mosi = (present_state == CS_SETUP || present_state == TRANSFER) ? tx_reg[7] : 1'b0;

    assign cs_n = (present_state == IDLE || present_state == DONE);

    assign busy = (present_state == CS_SETUP || present_state == TRANSFER);

    assign done = (present_state == DONE);

    assign rx_data = rx_reg;

endmodule
