set proj_dir [file normalize [file dirname [info script]]/..]

create_project -force riscv_soc_sim $proj_dir/sim/vivado_proj -part xc7a35ticsg324-1L

add_files [concat \
    [glob $proj_dir/rtl/core/*.v] \
    [glob $proj_dir/rtl/bus/*.v] \
    [glob $proj_dir/rtl/memory/*.v] \
    [glob $proj_dir/rtl/peripherals/*.v] \
    $proj_dir/rtl/soc_top.v \
]

add_files -fileset sim_1 $proj_dir/tb/tb_soc.v
set_property top tb_soc [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

launch_simulation
run all
