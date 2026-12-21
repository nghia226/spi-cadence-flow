#=========================================================
# Cadence RTL Compiler (v12.10) synthesis script
# Design: spi_master, GPDK045 (gsclib045, slow + fast libs)
#
# Environment overrides:
#   SPI_CADENCE_PROJ  project root (default: parent of this script's folder)
#   GPDK045           GPDK045 library root (LEF + timing libs)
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
set BASENAME spi_master

file mkdir $PROJ/syn/reports
file mkdir $PROJ/syn/output

set_attribute lib_search_path $GPDK/timing
set_attribute lef_library     $GPDK/gsclib045.lef
set_attribute hdl_search_path $PROJ/rtl

set_attribute library {slow.lib fast.lib}
set_attribute information_level 6
set_attribute hdl_error_on_blackbox true

read_hdl -v2001 {spi_master.v}
elaborate $BASENAME

read_sdc $PROJ/constraints/spi_master.sdc

check_design -unresolved
report timing -lint

synthesize -to_mapped -effort medium

report timing > $PROJ/syn/reports/${BASENAME}_timing.rep
report gates  > $PROJ/syn/reports/${BASENAME}_gates.rep
report area   > $PROJ/syn/reports/${BASENAME}_area.rep
report power  > $PROJ/syn/reports/${BASENAME}_power.rep

write_hdl -mapped > $PROJ/syn/output/${BASENAME}_syn.v
write_sdc         > $PROJ/syn/output/${BASENAME}_syn.sdc

puts "SYN_COMPLETED_OK"
exit
