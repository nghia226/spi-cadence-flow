#=========================================================
# MMMC setup for Cadence Encounter (EDI 13.10)
#   setup view : slow_view (slow.lib, RC worst at 125 C)
#   hold view  : fast_view (fast.lib, RC best  at   0 C)
#=========================================================

if {[info exists ::env(SPI_CADENCE_PROJ)]} {
    set PROJ [file normalize $::env(SPI_CADENCE_PROJ)]
} else {
    set PROJ [file normalize [file join [file dirname [info script]] ..]]
}
if {[info exists ::env(GPDK045)]} {
    set GPDK $::env(GPDK045)
} else {
    set GPDK /home/buet/cadence/EDI/share/FoundationFlows/EXAMPLES/PROTO/LIBS/GPDK/LIBS/GPDK045
}
if {[info exists ::env(CADENCE_TECH_DIR)]} {
    set TECH $::env(CADENCE_TECH_DIR)
} else {
    set TECH /home/buet/cadence/EDI/share/FoundationFlows/EXAMPLES/EDI/DESIGN/GPDK/TECH
}

create_library_set -name slow_set -timing [list $GPDK/timing/slow.lib]
create_library_set -name fast_set -timing [list $GPDK/timing/fast.lib]

create_constraint_mode -name func -sdc_files [list $PROJ/syn/output/spi_master_syn.sdc]

create_rc_corner -name rc_worst -cap_table $TECH/capTable -T 125
create_rc_corner -name rc_best  -cap_table $TECH/capTable -T 0

create_delay_corner -name slow_corner -library_set slow_set -rc_corner rc_worst
create_delay_corner -name fast_corner -library_set fast_set -rc_corner rc_best

create_analysis_view -name slow_view -constraint_mode func -delay_corner slow_corner
create_analysis_view -name fast_view -constraint_mode func -delay_corner fast_corner

set_analysis_view -setup {slow_view} -hold {fast_view}
