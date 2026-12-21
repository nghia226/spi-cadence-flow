#!/usr/bin/env python3
# Render preview images for the SPI master layout using KLayout (klayout.lay).
import sys
import klayout.lay as lay

GDS = sys.argv[1] if len(sys.argv) > 1 else "/work/spi.gds"
OUT_FULL = sys.argv[2] if len(sys.argv) > 2 else "/work/layout_full.png"
OUT_ZOOM = sys.argv[3] if len(sys.argv) > 3 else "/work/layout_zoom.png"
LYP = sys.argv[4] if len(sys.argv) > 4 else "/work/spi.lyp"

view = lay.LayoutView()
view.load_layout(GDS, True)
view.load_layer_props(LYP)
view.max_hier()
# Show only the routing / pin layers from spi_colors.lyp; hide everything else
# (cell interiors, instance labels, die outline fill).
KEEP = ("Metal", "Pin")
for lp in view.each_layer():
    name = lp.name or ""
    lp.visible = name.startswith(KEEP)
view.set_config("background-color", "#ffffff")
view.set_config("grid-visible", "false")
view.set_config("text-visible", "false")
view.set_config("rdb-visible", "false")
view.set_config("full-resolution", "true")

view.resize(1400, 1400)
view.zoom_fit()
view.save_image(OUT_FULL, 1400, 1400)

# Zoom into the core centre (spi_master die is ~67.7 x 66.2 um)
dbu = 2000.0
from klayout import db
box = db.DBox(24, 20, 44, 40)
view.zoom_box(box)
view.save_image(OUT_ZOOM, 1400, 1400)
print("wrote", OUT_FULL, OUT_ZOOM)
