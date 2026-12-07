# build.tcl - recreates the Vivado project for the Basys 3 parking sensor
#
#   GUI:        vivado -source build.tcl
#   Batch+bit:  vivado -mode batch -source build.tcl -tclargs -bit

set proj_name  parking_sensor
set part       xc7a35tcpg236-1          ;# Basys 3 (Artix-7 35T)
set top        parking_sensor
set sim_top    tb_parking_sensor         ;# change if your testbench entity has another name

set origin_dir [file normalize [file dirname [info script]]]
set proj_dir   [file join $origin_dir vivado_project]

create_project $proj_name $proj_dir -part $part -force
set_property target_language VHDL [current_project]
set_property simulator_language VHDL [current_project]

# Sources (taken from the repo folders as they really are)
add_files -norecurse -fileset sources_1 [glob -directory [file join $origin_dir design_sources]     *.vhd]
add_files -norecurse -fileset constrs_1 [glob -directory [file join $origin_dir constraints_sources] *.xdc]
add_files -norecurse -fileset sim_1     [glob -directory [file join $origin_dir simulation_sources]  *.vhd]

set_property top $top     [get_filesets sources_1]
set_property top $sim_top [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

# Optional: build all the way to the bitstream
if {[lsearch -exact $argv "-bit"] >= 0} {
    launch_runs impl_1 -to_step write_bitstream -jobs 4
    wait_on_run impl_1
    if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {
        error "Implementation failed - check vivado_project/$proj_name.runs/impl_1"
    }
    puts "Bitstream: [glob $proj_dir/$proj_name.runs/impl_1/*.bit]"
}
