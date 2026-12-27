# TUL PYNQ-Z2 v1.0, PL clock from Ethernet PHY
set_property -dict {PACKAGE_PIN H16 IOSTANDARD LVCMOS33} [get_ports clk_i]
create_clock -name clk125 -period 8.000 [get_ports clk_i]
set_property -dict {PACKAGE_PIN D19 IOSTANDARD LVCMOS33} [get_ports btn0_i]
set_property -dict {PACKAGE_PIN M20 IOSTANDARD LVCMOS33} [get_ports sw0_i]
set_property -dict {PACKAGE_PIN R14 IOSTANDARD LVCMOS33} [get_ports {led_o[0]}]
set_property -dict {PACKAGE_PIN P14 IOSTANDARD LVCMOS33} [get_ports {led_o[1]}]
set_property -dict {PACKAGE_PIN N16 IOSTANDARD LVCMOS33} [get_ports {led_o[2]}]
set_property -dict {PACKAGE_PIN M14 IOSTANDARD LVCMOS33} [get_ports {led_o[3]}]
# PMOD B pins 1, 2, 3. Instrument outputs only.
set_property -dict {PACKAGE_PIN W14 IOSTANDARD LVCMOS33 SLEW SLOW DRIVE 4} [get_ports pn_o]
set_property -dict {PACKAGE_PIN Y14 IOSTANDARD LVCMOS33 SLEW SLOW DRIVE 4} [get_ports sample_o]
set_property -dict {PACKAGE_PIN T11 IOSTANDARD LVCMOS33 SLEW SLOW DRIVE 4} [get_ports sync_o]
# Asynchronous inputs terminate at first synchronizer FF. No external
# synchronous receiver timing contract for LEDs or scope probes.
set_false_path -from [get_ports {btn0_i sw0_i}]
set_false_path -to [get_ports {led_o[*] pn_o sample_o sync_o}]
