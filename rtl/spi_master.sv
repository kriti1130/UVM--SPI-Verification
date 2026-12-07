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

  logic [$clog2(CLK_DIV)-1:0] clk_div_counter;
  logic sclk_rise, sclk_fall, sclk_d;

  always_ff@(posedge clk or negedge rst_n)
    begin
      if(!rst_n)
        begin
        clk_div_counter <= 0;
        sclk <= 0;
        end
      else
        begin
          if(clk_div_counter == CLK_DIV-1)
            begin
            clk_div_counter <= 0;
              sclk <= ~sclk;
            end
          else
            clk_div_counter <= clk_div_counter + 1;
          
        end
    end
  always_ff @(posedge clk or negedge rst_n)
    begin
      if(!rst_n) sclk_d <= 0;
      else sclk_d <= sclk;
    end

  assign sclk_rise = (~sclk_d && sclk);
  assign sclk_fall = (sclk_d && ~sclk);
  
endmodule
  
