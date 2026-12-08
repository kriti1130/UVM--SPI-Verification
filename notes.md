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

## Design decisions

- `start` is only acted on in IDLE. It is ignored in CS_SETUP, TRANSFER and DONE.
- `mosi` is 0 whenever no transfer is active (IDLE, DONE, after reset).
- `rx_data` holds its value from the 8th rising edge until the next transfer starts, so it is stable while `done` is high.
- `done` is high only in DONE, one clock cycle, after a real transfer. It is 0 in IDLE and after reset.
- The FSM controls the SPI clock. `sclk` toggles only in TRANSFER and is low in every other state.
- The half-period counter runs in CS_SETUP and TRANSFER and is held at 0 in IDLE and DONE. It restarts from 0 when TRANSFER begins, so the first `sclk` half period is the same length as every other one.
- Rising/falling is decided by the current `sclk` value at a toggle: `sclk == 0` means the toggle is a rising edge, `sclk == 1` means it is a falling edge. No separate drive/sample flags.
- One bit counter, counting rising edges (sampled bits). It must hold 0 to 8.

## FSM

| State | Outputs | What it does | Leaves when | Next |
|---|---|---|---|---|
| IDLE | cs_n=1, sclk=0, busy=0, done=0, mosi=0 | waits | `start`: latch `tx_data`, clear counters | CS_SETUP |
| CS_SETUP | cs_n=0, sclk=0, busy=1, done=0, mosi=tx_reg[7] | half-period counter runs | counter reaches limit; restart it at 0 | TRANSFER |
| TRANSFER | cs_n=0, busy=1, done=0, sclk toggles | rising toggle: sample `miso` into RX register, bit counter + 1. Falling toggle: shift TX register, drive next bit | falling toggle (sclk==1) with bit counter == 8 | DONE |
| DONE | cs_n=1, sclk=0, busy=0, done=1, mosi=0, rx_data holds | nothing | one clock cycle | IDLE |

## Edge counting

- A byte has 8 rising and 8 falling edges.
- Bit 7 is on `mosi` before the first rising edge (driven in CS_SETUP).
- After rising edges 1 to 7, the next falling edge drives the next bit.
- After rising edge 8, the next falling edge only brings `sclk` low and moves the FSM to DONE. `cs_n` must not rise while `sclk` is high.

## Reset behaviour (asynchronous, active low)

After `rst_n` goes low, even in the middle of a transfer:
- state = IDLE, `cs_n` = 1, `sclk` = 0, `busy` = 0, `done` = 0, `mosi` = 0
- `rx_data` = 0, all counters = 0
- the next `start` must behave like a first transfer, with no leftover bits

## Known corner cases (future tests)

1. `start` while `busy` is high: must be ignored.
2. `start` during the one-cycle DONE: lost, by design in version 1.
3. Reset in the middle of a transfer: outputs return to idle values immediately.
4. Back-to-back transfers: `cs_n` must go high between them.
5. `miso` constant 0, constant 1, and random.

## Version history

- v0: free-running clock divider plus edge pulses (works, but `sclk` runs when idle and the pulses arrive one cycle late). Superseded by the FSM-controlled clock.

## Open items

- [ ] Write the state enum and next-state logic
- [ ] Write the datapath (TX/RX shift registers, bit counter)
- [ ] Write the output logic
- [ ] Directed testbench with a simple slave model
