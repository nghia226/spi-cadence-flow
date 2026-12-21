#!/usr/bin/env python3
"""Render a placement/floorplan preview of spi_master_final.def + gsclib045.lef.

Usage: python render_placement.py <def> <lef> <out.png>
"""
import re
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle

DEF = sys.argv[1] if len(sys.argv) > 1 else "output/spi_master_final.def"
LEF = sys.argv[2] if len(sys.argv) > 2 else "gsclib045.lef"
OUT = sys.argv[3] if len(sys.argv) > 3 else "images/placement.png"

# ---------- LEF cell sizes ----------
lef_txt = open(LEF, errors="ignore").read()
size = {}
for m in re.finditer(r"MACRO (\S+)(.*?)END \1", lef_txt, re.S):
    s = re.search(r"SIZE ([\d.]+) BY ([\d.]+)", m.group(2))
    if s:
        size[m.group(1)] = (float(s.group(1)), float(s.group(2)))

# ---------- DEF ----------
def_txt = open(DEF, errors="ignore").read()
u = float(re.search(r"UNITS DISTANCE MICRONS (\d+)", def_txt).group(1))
die = re.search(r"DIEAREA \( (\S+) (\S+) \) \( (\S+) (\S+) \)", def_txt)
die_x0, die_y0, die_x1, die_y1 = [float(v) / u for v in die.groups()]

comp = def_txt[def_txt.find("COMPONENTS"):def_txt.find("END COMPONENTS")]
cells = []  # (kind, x, y, w, h)
for m in re.finditer(r"- (\S+) (\S+) .*?\+ (?:PLACED|FIXED) \( (\S+) (\S+) \)", comp):
    inst, cell, x, y = m.group(1), m.group(2), float(m.group(3)) / u, float(m.group(4)) / u
    w, h = size.get(cell, (0.3, 1.4))
    if cell.startswith("FILL"):
        kind = "Filler"
    elif cell.startswith(("CLKBUF", "CLKINV")):
        kind = "Clock buffer"
    elif cell.startswith(("DFF", "SDFF")):
        kind = "Flip-flop"
    else:
        kind = "Combinational"
    cells.append((kind, x, y, w, h))

# ---------- power shapes (stripes + rings) ----------
sn = def_txt[def_txt.find("SPECIALNETS"):def_txt.find("END SPECIALNETS")]
power_lines = []  # (x1, y1, x2, y2, width, shape)
lx = ly = 0.0
for m in re.finditer(r"(?:ROUTED|NEW)\s+Metal(\d+)\s+(\d+)\s+\+\s+SHAPE\s+(\w+)\s+\( (\S+) (\S+) \) \( (\S+) (\S+) \)", sn):
    layer, w, shape, x1, y1, x2, y2 = m.groups()
    w = float(w) / u
    def cv(x, y, prev_x, prev_y):
        xv = prev_x if x == "*" else float(x) / u
        yv = prev_y if y == "*" else float(y) / u
        return xv, yv
    x1v, y1v = cv(x1, y1, lx, ly)
    x2v, y2v = cv(x2, y2, x1v, y1v)
    lx, ly = x2v, y2v
    power_lines.append((x1v, y1v, x2v, y2v, w, shape, int(layer)))

fig, ax = plt.subplots(figsize=(7.2, 7.0), dpi=200)
ax.set_facecolor("white")
colors = {
    "Filler": "#e8e8e8",
    "Combinational": "#4c78a8",
    "Flip-flop": "#e45756",
    "Clock buffer": "#54a24b",
}
order = ["Filler", "Combinational", "Clock buffer", "Flip-flop"]
for kind in order:
    for k, x, y, w, h in cells:
        if k == kind:
            ax.add_patch(Rectangle((x, y), w, h, facecolor=colors[kind],
                                   edgecolor="none", zorder=2 if kind != "Filler" else 1))

# power stripes / rings (Metal5/6 only for clarity)
for x1, y1, x2, y2, w, shape, layer in power_lines:
    if layer not in (5, 6):
        continue
    col = "#8e44ad" if layer == 6 else "#b07cc6"
    if abs(x1 - x2) < 1e-6:  # vertical
        ax.add_patch(Rectangle((x1 - w / 2, min(y1, y2)), w, abs(y2 - y1),
                               facecolor=col, alpha=0.35, edgecolor="none", zorder=3))
    else:  # horizontal
        ax.add_patch(Rectangle((min(x1, x2), y1 - w / 2), abs(x2 - x1), w,
                               facecolor=col, alpha=0.35, edgecolor="none", zorder=3))

# IO pins as small dark stubs
pins = def_txt[def_txt.find("PINS"):def_txt.find("END PINS")]
for m in re.finditer(r"\+ LAYER (\S+) \( (-?\d+) (-?\d+) \) \( (-?\d+) (-?\d+) \)\s+\+ PLACED \( (\S+) (\S+) \) (\S+)", pins):
    px, py = float(m.group(6)) / u, float(m.group(7)) / u
    orient = m.group(8)
    pw = (float(m.group(4)) - float(m.group(2))) / u
    ph = (float(m.group(5)) - float(m.group(3))) / u
    if orient in ("E", "W"):
        pw, ph = max(pw, ph), min(pw, ph)
    else:
        pw, ph = min(pw, ph), max(pw, ph)
    ax.add_patch(Rectangle((px - pw / 2, py - ph / 2), max(pw, 0.25), max(ph, 0.25),
                           facecolor="#222222", edgecolor="none", zorder=4))

ax.add_patch(Rectangle((die_x0, die_y0), die_x1 - die_x0, die_y1 - die_y0,
                       facecolor="none", edgecolor="black", linewidth=1.2, zorder=5))
ax.add_patch(Rectangle((10.0, 10.07), 47.73, 46.17, facecolor="none",
                       edgecolor="#555555", linestyle="--", linewidth=0.8, zorder=5))
ax.set_xlim(die_x0 - 1, die_x1 + 1)
ax.set_ylim(die_y0 - 1, die_y1 + 1)
ax.set_aspect("equal")
ax.set_xlabel("x (um)", fontsize=8)
ax.set_ylabel("y (um)", fontsize=8)
ax.tick_params(labelsize=7)
handles = [Rectangle((0, 0), 1, 1, facecolor=colors[k]) for k in ["Flip-flop", "Clock buffer", "Combinational", "Filler"]]
handles.append(Rectangle((0, 0), 1, 1, facecolor="#8e44ad", alpha=0.35))
labels = ["Flip-flop", "Clock buffer", "Combinational", "Filler", "Power stripes (M6)"]
ax.legend(handles, labels, loc="upper right", fontsize=6, frameon=True)
ax.set_title("Placement and power grid", fontsize=9)
plt.tight_layout()
plt.savefig(OUT)
print("wrote", OUT)
