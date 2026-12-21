#!/usr/bin/env bash
# RTL-to-GDSII flow for spi_master: Cadence RTL Compiler -> Encounter (EDI 13.10)
#
# Adjust CADENCE PATH / env vars for your installation:
#   GPDK045         GPDK045 root (LEF + timing libs), default below
#   CADENCE_TECH_DIR  capTable directory, default below
#   SPI_CADENCE_PROJ  project root, default = directory containing this script
set -u

PROJ="${SPI_CADENCE_PROJ:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
export SPI_CADENCE_PROJ="$PROJ"
SUMMARY="$PROJ/run_summary.txt"

mkdir -p "$PROJ/syn/reports" "$PROJ/syn/output" "$PROJ/pnr" "$PROJ/reports" "$PROJ/output" "$PROJ/tmp"
export TMPDIR="$PROJ/tmp"
export TEMP="$PROJ/tmp"
export TMP="$PROJ/tmp"
export PATH="$HOME/cadence/EDI/bin:$HOME/cadence/IC615/tools/bin:$PATH"
export CDS_LIC_FILE="$HOME/cadence/IC615/ic6151license.dat"

echo "=== Starting RTL-to-GDSII flow for spi_master ===" | tee "$SUMMARY"
date | tee -a "$SUMMARY"

echo "[1/2] Running Cadence RTL Compiler (rc) synthesis..." | tee -a "$SUMMARY"
cd "$PROJ/syn"
rc -bg -nogui -files "$PROJ/scripts/syn.tcl" -logfile "$PROJ/syn/rc.log" -overwrite < /dev/null > "$PROJ/syn/rc.out" 2>&1
RC_EXIT=$?
echo "rc_exit=$RC_EXIT" | tee -a "$SUMMARY"
if [ ! -s "$PROJ/syn/output/spi_master_syn.v" ]; then
    echo "ERROR: Synthesis failed! Check $PROJ/syn/rc.out" | tee -a "$SUMMARY"
    tail -n 25 "$PROJ/syn/rc.out" >> "$SUMMARY"
    exit 1
fi

echo "[2/2] Running Cadence Encounter (EDI 13.10) PnR -> GDSII..." | tee -a "$SUMMARY"
cd "$PROJ/pnr"
encounter -nowin -init "$PROJ/scripts/pnr.tcl" -log "$PROJ/pnr/encounter.log" -overwrite < /dev/null > "$PROJ/pnr/encounter.out" 2>&1
ENC_EXIT=$?
echo "enc_exit=$ENC_EXIT" | tee -a "$SUMMARY"

echo "" >> "$SUMMARY"
echo "=== SYNTHESIS AREA ===" >> "$SUMMARY"
tail -n 10 "$PROJ/syn/reports/spi_master_area.rep" >> "$SUMMARY" 2>&1

echo "" >> "$SUMMARY"
echo "=== FLOW MILESTONES ===" >> "$SUMMARY"
grep -E "SYN_COMPLETED_OK|FLOW_STEP:" "$PROJ/syn/rc.out" "$PROJ/pnr/encounter.out" >> "$SUMMARY" 2>&1

echo "" >> "$SUMMARY"
echo "=== OUTPUT FILES ===" >> "$SUMMARY"
ls -lh "$PROJ/output/" >> "$SUMMARY" 2>&1

echo "" >> "$SUMMARY"
echo "=== DRC & CONNECTIVITY ===" >> "$SUMMARY"
cat "$PROJ/reports/drc_final.rpt" >> "$SUMMARY" 2>&1
grep -A 4 "Begin Summary" "$PROJ/reports/connectivity_final.rpt" >> "$SUMMARY" 2>&1

echo "=== Finished! Summary saved to $SUMMARY ===" | tee -a "$SUMMARY"
date | tee -a "$SUMMARY"
