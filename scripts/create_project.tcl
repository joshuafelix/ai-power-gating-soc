# Recreates the Vivado project from the sources in this repository.
#
#   Command line (from the repository root):
#       vivado -mode batch -source scripts/create_project.tcl
#   Then open it with:
#       vivado vivado_proj/soc_gating.xpr
#
#   Or inside the Vivado GUI Tcl console:
#       source <path-to-repo>/scripts/create_project.tcl

set repo_dir  [file normalize [file join [file dirname [info script]] ..]]
set proj_name soc_gating
set proj_dir  [file join $repo_dir vivado_proj]

create_project $proj_name $proj_dir -part xc7a100tcsg324-1 -force

# Design sources, testbenches and constraints
add_files -norecurse [glob -directory [file join $repo_dir rtl] *.v]
add_files -fileset sim_1 -norecurse [glob -directory [file join $repo_dir tb] *.v]
add_files -fileset constrs_1 -norecurse [file join $repo_dir constraints clk.xdc]

# Tops: soctop for synthesis, tb_soc_gating for simulation
set_property top soctop [get_filesets sources_1]
set_property top tb_soc_gating [get_filesets sim_1]

# Run simulations to completion when launched
set_property -name {xsim.simulate.runtime} -value {-all} -objects [get_filesets sim_1]

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

puts "Project created in $proj_dir"
