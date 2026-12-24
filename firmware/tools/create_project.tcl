# In a Vivado command shell, run from the repository root.
set fw [file dirname [file dirname [file normalize [info script]]]]
set root [file dirname $fw]
set mode [lindex $argv 0]
if {$mode eq ""} {set mode prebuilt}
if {$mode ni {prebuilt build}} {error "Choose prebuilt or build"}
set image [file join $fw $mode program.mem]
if {![file isfile $image]} {error "Missing $image. Build the firmware first."}
set deps [file join $root sources "top's dependencies"]
set dest [file join $root build [expr {$mode eq "build" ? "custom" : "prebuilt"}]]
if {[file exists [file join $dest soc.xpr]]} {error "Reopen $dest/soc.xpr or move the project before recreating."}
create_project soc $dest -part xc7s50csga324-1
set_property target_language Verilog [current_project]
add_files -norecurse [file join $root sources top.sv]
foreach path [glob -directory $deps *.sv] {
    if {[file tail $path] ne "cpu_tb.sv"} {add_files -norecurse $path}
}
add_files -norecurse $image
set_property file_type {Memory Initialization Files} [get_files program.mem]
add_files -norecurse [file join $deps "clock wizard" clk_wiz_0.xci]
generate_target all [get_ips clk_wiz_0]
add_files -fileset constrs_1 -norecurse [file join $root constraint Urbana.xdc]
add_files -fileset sim_1 -norecurse [file join $fw tests cpu_uart_tb.sv]
set_property top top [get_filesets sources_1]
set_property top cpu_uart_tb [get_filesets sim_1]
set_property strategy Performance_ExplorePostRoutePhysOpt [get_runs impl_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "Open $dest/soc.xpr. Firmware image: $image"
