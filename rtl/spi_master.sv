// Code your design here
module spi_master #(parameter CLK_DIV = 4)(
  input logic clk,
  input logic rst_n,
  input logic start,
  input logic [7:0] tx_data,
  input logic miso,
  output logic [7:0] rx_data,
  output logic busy,
  output logic done,
  output logic sclk,
  output logic mosi,
  output logic cs_n
);
  
  typedef enum {
    IDLE = 0,
    CS_SETUP = 1,
    TRANSFER = 2,
    DONE = 3
  } state_t;
  
  state_t present_state, next_state;
  
  logic [7:0] tx_reg, rx_reg;
  logic [3:0] bit_counter;
  logic toggle;

  logic [$clog2(CLK_DIV)-1:0] clk_div_counter;
  
  assign toggle = (clk_div_counter == (CLK_DIV -1));
  
  always_comb
    begin
      next_state = present_state;
      case(present_state)
        IDLE:
          if(start) next_state = CS_SETUP;
        CS_SETUP: 
          if(toggle) next_state = TRANSFER;
        TRANSFER:
          if(toggle && sclk==1 && bit_counter==8) next_state = DONE;
        DONE:
          next_state = IDLE;
        default: next_state = IDLE;
      endcase      
    end
  
  always_ff@(posedge clk or negedge rst_n)
    begin
      if(!rst_n)
        present_state <= IDLE;
      else
        present_state <= next_state;
    end

  always_ff @(posedge clk or negedge rst_n) begin
  if (!rst_n)
    clk_div_counter <= 0;
  else if (present_state == CS_SETUP || present_state == TRANSFER) 
    begin
     if (toggle) clk_div_counter <= 0;
     else        clk_div_counter <= clk_div_counter + 1'b1;
    end
  else
    clk_div_counter <= 0;
end
  
  always_ff@(posedge clk or negedge rst_n)
    begin
      if(!rst_n)
        sclk <= 0;
      else
        begin
          if(toggle && present_state == TRANSFER)
          sclk <= ~sclk;
          else
            sclk <= sclk;
        end 
    end
  
  always_ff @(posedge clk or negedge rst_n)
    begin
      if(!rst_n)
        begin
          bit_counter <= 0;
        end
      else
        begin
          if(present_state == IDLE && next_state == CS_SETUP)
            bit_counter <= 0;
          else
            if(toggle && sclk==0 && present_state == TRANSFER)
            bit_counter <= bit_counter + 1'b1;
        end
    end
  
  always_ff@(posedge clk or negedge rst_n)
    begin
      if(!rst_n)
        begin
        tx_reg <= 8'd0;
          rx_reg <= 8'd0;
        end
      else
        begin
          if(start && present_state == IDLE)
            tx_reg <= tx_data;
          if(toggle && sclk==0 && bit_counter!=8 && present_state == TRANSFER)
            rx_reg <= {rx_reg[6:0], miso};
          if(toggle && sclk==1 && bit_counter!=8 && present_state == TRANSFER)
            begin
              tx_reg <= {tx_reg[6:0],1'b0};
            end
        end
    end
  
  assign mosi = (present_state == CS_SETUP || present_state == TRANSFER) ? tx_reg[7] : 1'b0;
  assign cs_n    = (present_state == IDLE || present_state == DONE);
assign busy    = (present_state == CS_SETUP || present_state == TRANSFER);
assign done    = (present_state == DONE);
assign rx_data = rx_reg;
  
endmodule
  
