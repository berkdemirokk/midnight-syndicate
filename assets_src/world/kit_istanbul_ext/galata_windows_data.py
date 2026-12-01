"""Hand-measured window grids, balconies and shop awnings of the photo-front pictures the Galata facades use
(game/assets/world/kits/photo_fronts/*.jpg, 4 houses side by side). Coordinates were read off the pictures at 2000 x 1000
(x across the whole picture, y down); the script converts them to per-house 0..500 / 0..1000 units and writes
game/assets/world/kits/istanbul/galata_windows.json, which galata_decor.gd turns into real window surrounds, iron balconies
and awnings sitting exactly over the painted ones. Run: py -3.10 galata_windows_data.py
House record: cols [x0,x1], rows [y0,y1] (a window at every col x row), bal [x0,x1,rail_top_y,slab_bottom_y],
awn [x0,x1,top_y,bottom_y,"#colour" or "#a|#b" for stripes]. Houses left out (curtain walls, painted bays) get nothing."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "..", "game", "assets", "world", "kits", "istanbul", "galata_windows.json")

D = {
    "market_row_01": [
        dict(cols=[[65, 155], [212, 300], [360, 448]], rows=[[75, 195], [305, 425], [515, 640]], bal=[[165, 420, 172, 270]],
             awn=[20, 495, 740, 808, "#9a2a2a|#e0d4b8"]),
        dict(cols=[[560, 650], [697, 808], [862, 945]], rows=[[82, 210], [315, 440], [538, 648]], bal=[[660, 848, 180, 280], [695, 818, 425, 495]]),
        dict(cols=[[1068, 1150], [1205, 1290], [1357, 1443]], rows=[[85, 205], [308, 428], [533, 648]], bal=[[1145, 1370, 413, 525]],
             awn=[1010, 1500, 742, 820, "#3f5a47"]),
        dict(cols=[[1575, 1658], [1725, 1805], [1862, 1945]], rows=[[90, 215], [310, 440], [535, 655]], bal=[[1635, 1878, 183, 270], [1680, 1760, 425, 490]],
             awn=[1535, 1980, 745, 802, "#7a1f2c"]),
    ],
    "neon_row_01": [
        {}, dict(awn=[540, 970, 745, 808, "#85212a"]), {},
        dict(cols=[[1565, 1660], [1705, 1805], [1850, 1942]], rows=[[98, 215], [285, 405], [470, 590]], awn=[1528, 1985, 715, 790, "#1f4a3f"]),
    ],
    "modern_row_01": [
        {}, dict(cols=[[548, 650], [698, 806], [855, 958]], rows=[[68, 165], [200, 300], [333, 435], [470, 572], [608, 712]]), {}, {},
    ],
    "facade_row_01": [
        dict(cols=[[75, 140], [372, 432]], rows=[[120, 275], [400, 555]], awn=[28, 470, 745, 810, "#d6c7a4"]),
        dict(cols=[[565, 637], [892, 962]], rows=[[128, 278], [392, 552]], awn=[545, 975, 738, 800, "#7d1f2e"]),
        dict(cols=[[1068, 1128], [1388, 1442]], rows=[[138, 285], [405, 560]], awn=[1040, 1480, 745, 808, "#cdbd9c|#e6dcc4"]),
        dict(cols=[[1565, 1620], [1900, 1952]], rows=[[135, 282], [405, 562]], awn=[1545, 1975, 745, 812, "#5d7366"]),
    ],
    "facade_row_02": [
        dict(cols=[[78, 162], [215, 300], [355, 440]], rows=[[135, 295], [415, 575]], bal=[[143, 383, 262, 345], [143, 383, 548, 625]],
             awn=[55, 462, 735, 792, "#d9ccaa"]),
        dict(cols=[[545, 635], [880, 970]], rows=[[140, 300], [415, 578]], awn=[550, 965, 740, 805, "#2f5a44|#e3dcc4"]),
        dict(cols=[[1060, 1130], [1380, 1440]], rows=[[150, 305], [425, 585]], awn=[1050, 1450, 742, 798, "#d8cba9"]),
        dict(cols=[[1562, 1645], [1712, 1795], [1845, 1930]], rows=[[150, 305], [430, 585]], bal=[[1655, 1850, 275, 345]],
             awn=[1545, 1960, 742, 798, "#7a1f2b"]),
    ],
}

out = {}
for name, houses in D.items():
    out[name] = []
    for h, rec in enumerate(houses):
        ox = 500 * h
        r = {}
        if "cols" in rec:
            r["cols"] = [[x0 - ox, x1 - ox] for x0, x1 in rec["cols"]]
            r["rows"] = rec["rows"]
        if "bal" in rec:
            r["bal"] = [[x0 - ox, x1 - ox, a, b] for x0, x1, a, b in rec["bal"]]
        if "awn" in rec:
            x0, x1, a, b, c = rec["awn"]
            r["awn"] = [x0 - ox, x1 - ox, a, b, c]
        out[name].append(r)
with open(OUT, "w") as f:
    json.dump(out, f, separators=(",", ":"))
print("wrote", os.path.abspath(OUT))
