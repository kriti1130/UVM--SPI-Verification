SPI master spec

Fixed choices: mode 0 (CPOL=0, CPHA=0), 8 bits per transfer, MSB first, master only, one slave.

Module: spi_master #(parameter CLK_DIV = 4)

Port	                Dir	                                          Description
clk	                  in	                                          system clock
rst_n	                in	                                          active-low reset
start	                in	                                          one-cycle pulse to begin a transfer; ignored if busy
tx_data[7:0]	        in	                                          byte to send, latched on start
rx_data[7:0]	        out	                                          byte received, valid when done is high
busy	                out	                                          high from start until the transfer ends
done	                out	                                          one-cycle pulse when the transfer completes
sclk	                out	                                          SPI clock
mosi	                out	                                          master out
miso	                in	                                          master in
cs_n	                out	                                          active-low chip select

Timing rules:
- sclk idles low. Each half period is CLK_DIV system clock cycles, so one sclk period is 2 * CLK_DIV cycles.
- cs_n goes low when the transfer starts, and mosi shows bit 7 before the first sclk rising edge.
- On each rising edge of sclk, the master samples miso.
- On each falling edge of sclk, the master drives the next mosi bit.
- After the 8th bit, sclk returns low, cs_n goes high, done pulses for one clock, and busy goes low.

cs_n   ‾‾\______________________________/‾‾
sclk   ___/‾\_/‾\_/‾\_/‾\_/‾\_/‾\_/‾\_/‾\___
mosi   [b7 ][b6 ][b5 ][b4 ][b3 ][b2 ][b1 ][b0 ]
miso   sampled at each rising edge of sclk

FSM states: IDLE, CS_SETUP, TRANSFER, DONE. 
Besides the state register you need a clock-divider counter, a bit counter, and two shift registers (one for transmit, one for receive).
