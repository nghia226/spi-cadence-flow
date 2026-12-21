# 100 MHz clock constraint (10 ns period) for spi_master on GPDK045
create_clock -name clk -period 10.0 [get_ports clk]

set non_clk_inputs [remove_from_collection [all_inputs] [get_ports clk]]
set_input_delay  1.0 -clock clk $non_clk_inputs
set_output_delay 1.0 -clock clk [all_outputs]

set_false_path -from [get_ports rst_n]
