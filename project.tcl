# Run once from Vivado's Tcl console or project.cmd. Preserve user edits.
set root [file dirname [file normalize [info script]]]
cd $root
if {[file exists gui/pn16.xpr]} {
    open_project gui/pn16.xpr
} else {
    create_project pn16 gui -part xc7z020clg400-1
    set_property target_language VHDL [current_project]
    add_files -norecurse {rtl/pn16.vhd rtl/acf_scan.vhd rtl/pynq_top.vhd}
    add_files -fileset constrs_1 -norecurse pynq_z2.xdc
    add_files -fileset sim_1 -norecurse tb/tb_pn16.vhd
    set_property file_type {VHDL 2008} [get_files *.vhd]
    set_property top pynq_top [get_filesets sources_1]
    set_property top tb_pn16 [get_filesets sim_1]
    set_property generic {golden_g=../../../../../results/golden.txt} [get_filesets sim_1]
    set_property xsim.simulate.runtime {66 ms} [get_filesets sim_1]
    update_compile_order -fileset sources_1
    update_compile_order -fileset sim_1
}
if {$argc > 0 && [lindex $argv 0] eq "verify"} {
    launch_simulation
    close_sim
}
