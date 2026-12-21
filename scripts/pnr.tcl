#=========================================================
# Cadence Encounter Digital Implementation (EDI 13.10)
# Full PnR flow for spi_master on GPDK045
#
# Environment overrides:
#   SPI_CADENCE_PROJ  project root (default: parent of this script's folder)
#   GPDK045           GPDK045 library root (gsclib045.lef)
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

file mkdir $PROJ/pnr
file mkdir $PROJ/reports
file mkdir $PROJ/output

setMultiCpuUsage -localCpu 1

# B1. Import & Floorplan
set init_mmmc_file $PROJ/scripts/mmmc.tcl
set init_top_cell  $BASENAME
set init_verilog   $PROJ/syn/output/${BASENAME}_syn.v
set init_lef_file  [list $GPDK/gsclib045.lef]
set init_pwr_net   VDD
set init_gnd_net   VSS
init_design

setAnalysisMode -analysisType onChipVariation -cppr both
checkDesign -all -outDir $PROJ/pnr/checkDesign
floorPlan -site CoreSite -r 1.0 0.7 10 10 10 10
puts "FLOW_STEP: 1_FLOORPLAN_OK"

# B3. Power plan: rings Metal5/Metal6, vertical Metal6 stripes, followpins
deleteAllPowerPreroutes
globalNetConnect VDD -type pgpin -pin VDD -all
globalNetConnect VSS -type pgpin -pin VSS -all
globalNetConnect VDD -type tiehi -all
globalNetConnect VSS -type tielo -all
applyGlobalNets

addRing \
    -nets {VDD VSS} \
    -type core_rings \
    -follow core \
    -layer {top Metal5 bottom Metal5 left Metal6 right Metal6} \
    -width 2 -spacing 1.5 -offset 0.5 \
    -stacked_via_top_layer Metal6 \
    -stacked_via_bottom_layer Metal1

addStripe \
    -nets {VDD VSS} \
    -layer Metal6 \
    -direction vertical \
    -width 1.25 -spacing 1.5 \
    -set_to_set_distance 15 \
    -start_from left -start_x 5 \
    -stacked_via_top_layer Metal6 \
    -stacked_via_bottom_layer Metal1

sroute \
    -connect {corePin} \
    -layerChangeRange {Metal1 Metal6} \
    -nets {VDD VSS} \
    -allowJogging true \
    -allowLayerChange true
puts "FLOW_STEP: 2_POWER_OK"

# B4. Placement
setPlaceMode -timingDriven true -congEffort auto
placeDesign
puts "FLOW_STEP: 3_PLACE_OK"

# B5 & B6. CTS + post-CTS optimization
createClockTreeSpec \
    -bufferList {CLKBUFX2 CLKBUFX4 CLKBUFX8 CLKBUFX12 CLKBUFX16 CLKBUFX20 CLKINVX1 CLKINVX2 CLKINVX4 CLKINVX8} \
    -file $PROJ/pnr/clock.ctstch
clockDesign \
    -specFile $PROJ/pnr/clock.ctstch \
    -outDir $PROJ/reports/cts

optDesign -postCTS -drv
optDesign -postCTS -hold
puts "FLOW_STEP: 4_CTS_OK"

# B7 & B8. Routing + post-route optimization
setNanoRouteMode -routeWithTimingDriven true
setNanoRouteMode -routeWithSiDriven true
setNanoRouteMode -drouteFixAntenna true
setNanoRouteMode -routeTopRoutingLayer 6
setNanoRouteMode -routeBottomRoutingLayer 1

routeDesign
optDesign -postRoute -drv
optDesign -postRoute -hold
ecoRoute
puts "FLOW_STEP: 5_ROUTE_OK"

# B9. Filler cells
set fillerCells {FILL1 FILL2 FILL4 FILL8 FILL16 FILL32 FILL64}
setFillerMode -corePrefix ${BASENAME}_FILL -core $fillerCells
addFiller -cell $fillerCells -prefix ${BASENAME}_FILL -markFixed
puts "FLOW_STEP: 6_FILLER_OK"

# B10. Signoff checks & GDSII output
verify_drc -report $PROJ/reports/drc_final.rpt
verifyGeometry -report $PROJ/reports/geometry_final.rpt
verifyConnectivity -type all -report $PROJ/reports/connectivity_final.rpt
verifyProcessAntenna -report $PROJ/reports/antenna_final.rpt

report_timing        > $PROJ/reports/worst_setup.rpt
report_timing -early > $PROJ/reports/worst_hold.rpt
report_power -outfile $PROJ/reports/power_final.rpt
summaryReport -noHtml -outfile $PROJ/reports/design_summary.rpt

timeDesign -postRoute       -outDir $PROJ/reports -prefix final_setup
timeDesign -postRoute -hold -outDir $PROJ/reports -prefix final_hold

saveNetlist $PROJ/output/${BASENAME}_final.v
write_sdf   $PROJ/output/${BASENAME}_final.sdf
write_sdc   $PROJ/output/${BASENAME}_final.sdc
defOut      $PROJ/output/${BASENAME}_final.def
streamOut   $PROJ/output/${BASENAME}_final.gds -libName DesignLib -units 1000
saveDesign  $PROJ/output/${BASENAME}_final.enc

puts "FLOW_STEP: 7_SIGNOFF_GDS_OK"
exit
