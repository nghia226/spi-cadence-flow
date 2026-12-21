# ####################################################################

#  Created by Encounter(R) RTL Compiler v12.10-s012_1 on Mon Dec 21 08:39:13 +0600 2026

# ####################################################################

set sdc_version 1.7

set_units -capacitance 1000.0fF
set_units -time 1000.0ps

# Set the current design
current_design spi_master

create_clock -name "clk" -add -period 10.0 -waveform {0.0 5.0} [get_ports clk]
set_false_path -from [get_ports rst_n]
set_clock_gating_check -setup 0.0 
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports rst_n]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {clk_div[7]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {clk_div[6]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {clk_div[5]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {clk_div[4]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {clk_div[3]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {clk_div[2]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {clk_div[1]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {clk_div[0]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports cpol]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports cpha]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports tx_wr_en]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {tx_wr_data[7]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {tx_wr_data[6]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {tx_wr_data[5]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {tx_wr_data[4]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {tx_wr_data[3]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {tx_wr_data[2]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {tx_wr_data[1]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {tx_wr_data[0]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports rx_rd_en]
set_input_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports spi_miso]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports tx_full]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports tx_empty]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {rx_rd_data[7]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {rx_rd_data[6]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {rx_rd_data[5]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {rx_rd_data[4]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {rx_rd_data[3]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {rx_rd_data[2]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {rx_rd_data[1]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports {rx_rd_data[0]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports rx_full]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports rx_empty]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports busy]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports spi_sclk]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports spi_mosi]
set_output_delay -clock [get_clocks clk] -add_delay 1.0 [get_ports spi_cs_n]
set_dont_use [get_lib_cells gpdk045bc/HOLDX1]
