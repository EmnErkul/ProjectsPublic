set root [file dirname [file normalize [info script]]]
cd $root
file mkdir build results
set_part xc7z020clg400-1
read_vhdl -vhdl2008 [list rtl/pn16.vhd rtl/acf_scan.vhd rtl/pynq_top.vhd]
read_xdc pynq_z2.xdc
synth_design -top pynq_top -part xc7z020clg400-1
opt_design
place_design
route_design
report_route_status -file results/route.rpt
report_utilization -file results/utilization.rpt
report_utilization -hierarchical -file results/hierarchy.rpt
report_timing_summary -file results/timing.rpt
report_io -file results/pins.rpt
report_drc -file results/drc.rpt
foreach type {max min} {
    set path [get_timing_paths -delay_type $type -max_paths 1]
    if {![llength $path] || [get_property SLACK $path] < 0} {error "Timing failed ($type)"}
}
write_checkpoint -force build/pn16_routed.dcp
write_bitstream -force results/pn16.bit
puts "PN16_BUILD_PASS"
