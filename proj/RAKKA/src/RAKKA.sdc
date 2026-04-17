//Copyright (C)2014-2026 GOWIN Semiconductor Corporation.
//All rights reserved.
//File Title: Timing Constraints file
//Tool Version: V1.9.9.03 (64-bit) 
//Created Time: 2026-04-17 16:09:21
create_clock -name CLK -period 20 -waveform {0 10} [get_ports {clk}]
create_clock -name SWCLK -period 100 -waveform {0 50} [get_ports {swclk}]
set_clock_groups -asynchronous -group [get_clocks {CLK}] -group [get_clocks {SWCLK}]
