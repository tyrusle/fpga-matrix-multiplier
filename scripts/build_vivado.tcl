set script_dir [file dirname [file normalize [info script]]]
set repo_root [file normalize [file join $script_dir ..]]
set output_dir [file normalize [file join $repo_root build basys3]]
file mkdir $output_dir
cd $output_dir

read_verilog -sv [file join $repo_root rtl matrix_multiplier.sv]
read_verilog -sv [file join $repo_root rtl basys3_top.sv]
read_xdc [file join $repo_root constraints basys3.xdc]

synth_design -top basys3_top -part xc7a35tcpg236-1
opt_design
place_design
route_design
report_timing_summary -file [file join $output_dir timing_summary.rpt]
report_power -file [file join $output_dir power_estimate.rpt]
write_bitstream -force [file join $output_dir basys3_matrix_multiplier.bit]
