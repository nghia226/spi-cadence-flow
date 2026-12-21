# SPI Master ASIC — Cadence RTL-to-GDSII Flow

A complete RTL-to-GDSII implementation of an 8-bit full-duplex SPI master on
**GPDK045 (gsclib045)** using the commercial **Cadence** toolchain: RTL Compiler
12.10 for synthesis and Encounter Digital Implementation (EDI) 13.10 for
place & route, with signoff checks for timing, DRC, connectivity, antenna and
power.

![Flow](https://img.shields.io/badge/flow-Cadence%20RC%20%E2%86%92%20EDI-blue)
![PDK](https://img.shields.io/badge/PDK-GPDK045%20%2F%20gsclib045-green)
![Signoff](https://img.shields.io/badge/signoff-0%20DRC%20%C2%B7%200%20setup%20%C2%B7%200%20hold-brightgreen)

<p align="center">
  <img src="images/layout_full.png" width="440" alt="Final routed layout with power grid">
  <img src="images/routing.png" width="440" alt="Detailed routing">
</p>

## Design at a glance

| Item | Value |
|---|---|
| Function | SPI master, 8-bit full-duplex, CPOL/CPHA modes 0–3 |
| Buffering | 4-entry TX FIFO and 4-entry RX FIFO (8-bit) |
| Clocking | Programmable SCLK half-period (`clk_div`, 8-bit) |
| RTL | Verilog-2001, synthesizable, no vendor primitives (`rtl/spi_master.v`) |
| Process | GPDK045, gsclib045 (slow + fast corner libraries) |
| Constraint | 10 ns clock (100 MHz), 1 ns input/output delay, `rst_n` false path |
| Standard cells | 349 (121 flip-flops, 16 inverters, 48 AOI22X1, … see cell report) |
| Cell area / core area | 1.558,86 µm² / 2.203,69 µm² → **70,7 % utilization** |
| Die area | 67,73 × 66,24 µm = 4.486,44 µm² (27 cell rows) |
| Setup / hold slack | **+6,024 ns** / **+0,089 ns**, TNS 0, 0 violating paths |
| Power | 0,204 mW (internal 0,1745, switching 0,0294, leakage 0,0616 µW) |
| Signoff | 0 DRC, 0 geometry, 0 antenna, connectivity clean, 0 DRV |

## Flow

```mermaid
flowchart LR
    RTL["spi_master.v<br/>RTL"] --> SYN["Synthesis<br/>Cadence RTL Compiler 12.10"]
    SYN --> FP["Floorplan<br/>70 % utilization"]
    FP --> PWR["Power plan<br/>rings + stripes + sroute"]
    PWR --> PL["Placement<br/>timing-driven"]
    PL --> CTS["CTS + post-CTS opt"]
    CTS --> RT["NanoRoute + post-route opt"]
    RT --> FIN["Filler, verify, GDSII"]
    FIN --> SGN["Signoff<br/>STA · power · DRC · connectivity · antenna"]
```

Two analysis views are used (`scripts/mmmc.tcl`): `slow_view` (slow.lib, RC
worst, 125 °C) for setup and `fast_view` (fast.lib, RC best, 0 °C) for hold,
with OCV and CPPR enabled (`setAnalysisMode -analysisType onChipVariation -cppr both`).

Every stage is driven by the Cadence Tcl scripts in `scripts/`; the walkthrough
of each stage and what each report answers is in [`docs/flow.md`](docs/flow.md).

## Quality of results

### Timing (post-route, `reports/final_setup.summary`, `reports/final_hold_hold.summary`)

| Check | Result |
|---|---|
| Setup WNS (all / reg2reg / in2reg / reg2out) | +6,024 / +7,522 / +6,024 / +8,017 ns |
| Setup TNS / violating paths | 0,000 ns / 0 of 295 |
| Hold WNS (all / reg2reg / in2reg / reg2out) | +0,089 / +0,089 / +0,960 / +1,116 ns |
| Hold TNS / violating paths | 0,000 ns / 0 of 295 |
| Max cap / max transition / max fanout / max length | 0 / 0 / 0 / 0 |
| SI glitch violations | 0 |
| Worst setup path | `clk_div[2]` → `tx_shreg_reg[0]/D` (arrival 3,974 ns, slack +6,024 ns) |
| Worst hold path | `rx_mem_reg[0][6]/Q` → `rx_mem_reg[0][6]/D` (slack +0,089 ns) |

### Area and power

| Metric | Value |
|---|---|
| Logic cells in final netlist | 349 (+ 348 filler cells) |
| Standard cell area (excluding physical cells) | 1.558,86 µm² |
| Core area / chip area | 2.203,69 µm² / 4.486,44 µm² |
| Core utilization (std cells / core) | 70,7 % |
| Internal / switching / leakage power | 0,1745 mW / 0,0294 mW / 61,6 nW |
| Total power (default activity 0,2, slow_view 1,08 V) | **0,204 mW** |
| Clock tree | 121 sinks, 2 clock buffers, 1 level, 1 subtree |

### Reliability

| Check | Result |
|---|---|
| `verify_drc` | 0 violations |
| `verifyGeometry` | 0 (cells, same-net, wiring, antenna, short, overlap) |
| `verifyConnectivity -type all` | “Found no problems or warnings” |
| `verifyProcessAntenna` | 0 violations |
| Power grid | Metal5/6 core ring, 20 vertical Metal6 stripes, Metal1 followpins |
| Final DEF has PG stripes | 20 STRIPE + 16 RING + 336 COREWIRE shapes |

## More views

All views are captured directly from the **Cadence Encounter 13.10 GUI**
(`dumpToGIF`) on the signed-off database (`spi_master_final.enc.dat`).

<details>
<summary>Placement, clock tree, worst setup path and core zoom</summary>

| Placement | Clock tree (`clk`) |
|---|---|
| ![Placement](images/placement.png) | ![Clock tree](images/clock_tree.png) |

| Worst setup path | Core routing detail (zoom) |
|---|---|
| ![Worst setup path](images/worst_path.png) | ![Core zoom](images/layout_zoom.png) |

</details>

## Repository layout

```text
spi-cadence-flow/
├── rtl/spi_master.v            # synthesizable SPI master (Verilog-2001)
├── tb/tb_spi_master.v          # self-checking loopback testbench
├── constraints/spi_master.sdc  # 10 ns clock, 1 ns I/O delays, rst_n false path
├── scripts/
│   ├── syn.tcl                 # RTL Compiler synthesis script
│   ├── pnr.tcl                 # Encounter P&R script (B1–B10)
│   └── mmmc.tcl                # slow/fast analysis views + RC corners
├── run_all.sh                  # one-command RC → Encounter run
├── syn/output/                 # spi_master_syn.v / .sdc
├── pnr/run.log                 # clean run log (streamOut finished)
├── reports/                    # setup/hold/power/design summaries, DRC, connectivity, antenna, CTS
├── output/                     # final GDS, DEF, netlist, SDC, SDF
├── images/                     # routed layout + routing detail (GDS viewer renders)
├── docs/flow.md                # stage-by-stage walkthrough
└── README.md
```

## Reproduce

Requirements: Cadence RTL Compiler 12.10 (`rc`), Cadence Encounter EDI 13.10
(`encounter`) and GPDK045 (`gsclib045.lef`, `slow.lib`, `fast.lib`, `capTable`).

```bash
# point to your GPDK045 installation (defaults are for the course VM)
export GPDK045=/path/to/GPDK045
export CADENCE_TECH_DIR=/path/to/GDK/TECH

./run_all.sh        # rc -files scripts/syn.tcl, then encounter -init scripts/pnr.tcl
```

Simulation needs only Icarus Verilog:

```bash
iverilog -g2001 -o /tmp/spi_tb.vvp rtl/spi_master.v tb/tb_spi_master.v && vvp /tmp/spi_tb.vvp
# PASS: all 4 SPI loopback bytes matched.
```

## Scope and limitations

- Educational GPDK045 flow: single 1,08 V rail, 2 library corners (slow 125 °C,
  fast 0 °C), no IR-drop/EM analysis, no foundry signoff decks.
- Power is a vectorless estimate at the tool's default switching activity (0,2).
- `spi_miso` is sampled directly by the system clock (no 2-FF synchronizer);
  correct when SPI is synchronous to `clk`, needs sync cells for asynchronous use.
- Each FIFO byte is transferred as its own frame; `spi_cs_n` is high for one
  `clk` cycle between back-to-back bytes.
- The 10 ns clock constraint leaves 6 ns of setup slack; the register-to-register
  slack (+7,52 ns) suggests ≈2,5 ns (≈400 MHz) is achievable if tightened.
- The testbench covers mode 0 loopback only; modes 1–3 and FIFO corner cases
  are verified by construction and should get dedicated tests.
- Encounter 13.10 prints `ENCOAX-142/820/850` warnings on startup in this VM
  (OpenAccess shared library does not load); they do not affect place, route,
  extraction or stream-out — the flow completes with `Streamout is finished!`.

## License

MIT — see [LICENSE](LICENSE).
