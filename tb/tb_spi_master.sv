module tb_spi_master;
  logic clk=0;
  logic sclk;
  logic [7:0] rx_data;
  logic [7:0] tx_data;
  logic miso;
  logic mosi;
  logic cs_n;
  logic start;
  logic busy;
  logic done;
  logic rst_n;

  spi_master #(
    .CLK_DIV(4)
  )dut(
    .clk(clk),
    .sclk(sclk),
    .mosi(mosi),
    .miso(miso),
    .busy(busy),
    .done(done),
    .start(start),
    .rx_data(rx_data),
    .tx_data(tx_data),
    .cs_n(cs_n),
    .rst_n(rst_n)
  );

  always #5 clk = ~clk;

  initial begin
    rst_n   = 0;
    start   = 0;
    tx_data = 0;
    miso    = 0;
    repeat(5) @(negedge clk);

    rst_n =1;

    @(negedge clk); 

  if (cs_n !== 1'b1)
    $error("CS_N should be HIGH after reset");
else
    $display("CS_N reset check PASSED");

  if (done !== 1'b0)
    $error("done should be LOW after reset");
else
  $display("done reset check PASSED");

  if (busy !== 1'b0)
    $error("busy should be LOW after reset");
else
  $display("busy reset check PASSED");

  if (mosi !== 1'b0)
    $error("mosi should be zero after reset");
else
  $display("mosi reset check PASSED");

  if (sclk !== 1'b0)
    $error("sclk should be LOW after reset");
else
  $display("sclk reset check PASSED");

  if (rx_data !== 8'h00)
    $error("rx_data should be ZERO after reset");
else
  $display("rx_data reset check PASSED");

    @(negedge clk);
    start = 1;
    tx_data = 8'hA5;

    @(negedge clk);
    start=0;

    if (cs_n !== 1'b0)
      $error("CS_N should be LOW after start");
else
    $display("CS_N check PASSED");

    if (busy !== 1'b1)
      $error("busy should be HIGH after start");
else
  $display("busy check PASSED");
    
  
  #100;
  $finish;
  end
endmodule
