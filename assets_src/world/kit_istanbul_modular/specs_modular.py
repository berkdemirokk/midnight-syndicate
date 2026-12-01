"""Parameter sets of the modular Istanbul kit, shared by build_modular.py (Blender) and impostor_facade.py (plain Python)."""

FH = 3.0                                # storey height
SHOPS = {   # awning materials (stripe pair), shutter kind, interior card
    "bakkal": (("M_Apt_AwningGreen", "M_Plaster_Apt_Cream"), False, 0),
    "kahvehane": (("M_Apt_AwningBlue", "M_Plaster_Apt_Cream"), False, 1),
    "firin": (("M_Awning_Red", "M_Plaster_Apt_Cream"), False, 0),
    "oto": (("M_Apt_AwningOchre", "M_Apt_AwningOchre"), True, 3),
    "mixed": (("M_Awning_Teal", "M_Plaster_Apt_Cream"), False, 2),
    # Dolapdere shop kinds (new keys only: the existing blocks never name them)
    "cay": (("M_Apt_AwningBlue", "M_Plaster_Apt_Cream"), False, 1),
    "kirtasiye": (("M_Awning_Teal", "M_Plaster_Apt_Cream"), False, 2),
    "yedek": (("M_Apt_AwningOchre", "M_Apt_AwningOchre"), True, 3),
    "ekmek": (("M_Awning_Red", "M_Plaster_Apt_Cream"), False, 0),
}
# bal: one string per upper floor, one char per bay: g glass balcony, o open balcony, b angled bay, . plain window
SPECS = [
    dict(id="bld_apt", variant="a1", name="A1 five storeys cream, glass balconies, bakkal", F=5, W=11.0, D=14.0, N=3, GH=3.9,
         wall="M_Plaster_Apt_Cream", trim="M_Plaster_Apt_Grey", base="M_Concrete_Stained", lobby="L", shop=["bakkal"],
         bal=["g.g", ".g.", "g.g", ".g."], roof="flat", tanks=2, dishes=2, ac=3, stair=True),
    dict(id="bld_apt", variant="a2", name="A2 six storeys ochre, glass balconies, firin", F=6, W=11.6, D=13.0, N=3, GH=4.1,
         wall="M_Plaster_Apt_Ochre", trim="M_Plaster_Apt_Cream", base="M_Concrete_Smooth", lobby="R", shop=["firin"],
         bal=["ggg", "g.g", "ggg", "g.g", "ggg"], roof="flat", tanks=1, dishes=3, ac=2, stair=True),
    dict(id="bld_apt", variant="b1", name="B1 six storeys pink, open balconies, kahvehane", F=6, W=10.0, D=14.0, N=3, GH=3.8,
         wall="M_Plaster_Apt_Pink", trim="M_Plaster_Apt_Cream", base="M_Concrete_Stained", lobby="C", shop=["kahvehane"],
         bal=[".o.", "ooo", ".o.", "ooo", ".o."], roof="flat", tanks=2, dishes=1, ac=4, stair=False),
    dict(id="bld_apt", variant="b2", name="B2 five storeys sage, four bays, oto yedek parca", F=5, W=12.4, D=15.0, N=4, GH=4.0,
         wall="M_Plaster_Apt_Sage", trim="M_Plaster_Apt_Grey", base="M_Concrete_Stained", lobby="L", shop=["oto"],
         bal=["o..o", ".oo.", "o..o", ".oo."], roof="flat", tanks=1, dishes=2, ac=5, stair=True),
    dict(id="bld_apt", variant="c1", name="C1 four storeys old block with cumba bays, tiled hip roof, bakkal", F=4, W=12.0, D=13.0, N=3, GH=3.7,
         wall="M_Plaster_Apt_Ochre", trim="M_Plaster_Apt_Cream", base="M_Brick_Painted", lobby="R", shop=["bakkal"],
         bal=[".b.", ".b.", ".b."], roof="hip", tanks=0, dishes=2, ac=1, stair=False),
    dict(id="bld_apt", variant="c2", name="C2 four storeys pink, bays on the left bay, tiled hip roof, firin", F=4, W=10.6, D=12.5, N=3, GH=3.7,
         wall="M_Plaster_Apt_Pink", trim="M_Plaster_Apt_Cream", base="M_Concrete_Smooth", lobby="L", shop=["firin"],
         bal=["b..", "b.o", "b.."], roof="hip", tanks=0, dishes=1, ac=2, stair=False),
    dict(id="bld_apt", variant="d1", name="D1 seven storeys renewal block, wide open balconies, oto yedek parca", F=7, W=9.2, D=15.0, N=2, GH=3.9,
         wall="M_Plaster_Apt_Grey", trim="M_Plaster_Apt_Cream", base="M_Concrete_Stained", lobby="R", shop=["oto"],
         bal=["oo", "oo", "oo", "oo", "oo", "oo"], roof="flat", tanks=2, dishes=2, ac=3, stair=True),
    dict(id="bld_apt", variant="d2", name="D2 seven storeys terracotta, glass balconies, two shops", F=7, W=10.4, D=14.0, N=3, GH=3.9,
         wall="M_Plaster_Apt_Terra", trim="M_Plaster_Apt_Cream", base="M_Concrete_Stained", lobby="C", shop=["kahvehane", "bakkal"],
         bal=["ggg", "ggg", "ggg", "ggg", "ggg", "ggg"], roof="flat", tanks=1, dishes=3, ac=2, stair=True),
    dict(id="bld_apt", variant="e1", name="E1 six storeys corner-type block, mixed balconies, wide bakkal", F=6, W=13.0, D=14.0, N=4, GH=4.2,
         wall="M_Plaster_Apt_Cream", trim="M_Plaster_Apt_Pink", base="M_Concrete_Smooth", lobby="C", shop=["bakkal", "mixed"],
         bal=["g.og", "o.go", "g.og", "o.go", "g.og"], roof="flat", tanks=2, dishes=2, ac=4, stair=True),
    dict(id="bld_apt", variant="e2", name="E2 six storeys sage, double-height shop for the SHATO sign", F=6, W=14.4, D=14.0, N=4, GH=4.9,
         wall="M_Plaster_Apt_Sage", trim="M_Plaster_Apt_Cream", base="M_Concrete_Smooth", lobby="L", shop=["shato"],
         bal=["gogg", "g.g.", "gogg", "g.g.", "gogg"], roof="flat", tanks=1, dishes=2, ac=3, stair=True),
]

# ----------------------------------------------------------------------------- Dolapdere families (ids bld_dd_*, reusable by later districts)
# family "shed": workshop shed row (sanayi). bays: one char per repair bay, c closed shutter, h half-open shutter, o open (interior with lift,
#   tyres, shelves). F storeys (1 or 2). roof "gable" = corrugated low-pitch gable (ridge along the front), "flat" = concrete roof with parapet.
# family "stone": late-Ottoman stone / brick block with cumba bays, rusticated plinth, cornice, shuttered windows, shop ground floor.
#   bal: one string per upper floor, b cumba bay, . plain window.  roof "hip" tiled or "flat".
# family "apt70": 1960s-70s concrete apartman, open balconies with laundry lines. bal: o open balcony, . plain window, c closed-in balcony.
#   accent: render colour behind the balconies; laundry: one string per floor (1 = a laundry line on that balcony).
DD_SPECS = [
    dict(id="bld_dd", variant="f1", family="shed", name="F1 workshop shed row, three bays (half open, open, closed), corrugated gable roof",
         F=1, W=15.0, D=17.0, GH=4.7, bays=["h", "o", "c"], shutters=["M_Dd_ShutterGreen", "M_Dd_ShutterGrey", "M_Dd_ShutterRust"],
         wall="M_Brick_Painted", trim="M_Concrete_Smooth", base="M_Concrete_Stained", roof="gable", tanks=0, dishes=0, ac=0),
    dict(id="bld_dd", variant="f2", family="shed", name="F2 two-storey workshop block, two bays (open, half open), offices above, concrete roof",
         F=2, W=10.4, D=15.0, GH=4.7, bays=["o", "h"], shutters=["M_Dd_ShutterBlue", "M_Dd_ShutterRust"],
         wall="M_Plaster_Apt_Faded", trim="M_Concrete_Smooth", base="M_Concrete_Stained", roof="flat", tanks=2, dishes=1, ac=3),
    dict(id="bld_dd", variant="g1", family="stone", name="G1 five-storey late-Ottoman block, ochre render, cumba bays on floors 1-3, tiled hip roof, bakkal",
         F=5, W=12.2, D=13.0, N=3, GH=4.2, FH=3.2, wall="M_Plaster_Apt_Ochre", trim="M_Stone_Ashlar", base="M_Stone_Ashlar",
         lobby="R", shop=["bakkal"], bal=[".b.", ".b.", ".b.", "..."], roof="hip", tanks=0, dishes=1, ac=1),
    dict(id="bld_dd", variant="g2", family="stone", name="G2 four-storey brick block with stone bands, cumba on the left bay, flat roof behind a heavy cornice, cay ocagi",
         F=4, W=10.6, D=12.5, N=3, GH=4.0, FH=3.3, wall="M_Brick_Red", trim="M_Stone_Ashlar", base="M_Stone_Dark",
         lobby="L", shop=["cay"], bal=["b..", "b..", "b.."], roof="flat", tanks=1, dishes=1, ac=2),
    dict(id="bld_dd", variant="h1", family="apt70", name="H1 seven-storey 1970s apartman, faded ochre render, rust accents, laundry balconies",
         F=7, W=11.4, D=14.0, N=3, GH=4.0, wall="M_Plaster_Apt_Faded", accent="M_Plaster_Apt_Rust", trim="M_Concrete_Smooth",
         base="M_Concrete_Stained", lobby="C", shop=["yedek"],
         bal=["ooo", "o.o", "ooo", ".oo", "ooo", "o.o"], laundry=["101", "010", "110", "011", "101", "010"],
         roof="flat", tanks=3, dishes=3, ac=4, stair=True),
    dict(id="bld_dd", variant="h2", family="apt70", name="H2 six-storey 1960s apartman, washed-green render, rust accents, four bays, bakkal and kirtasiye",
         F=6, W=13.0, D=13.5, N=4, GH=4.0, wall="M_Plaster_Apt_Wash", accent="M_Plaster_Apt_Rust", trim="M_Concrete_Smooth",
         base="M_Concrete_Stained", lobby="C", shop=["bakkal", "kirtasiye"],
         bal=["oo.o", "o.oo", "oo.o", "o.oo", "oo.o"], laundry=["1001", "0110", "1010", "0101", "1001"],
         roof="flat", tanks=2, dishes=4, ac=5, stair=True),
]
SPECS += DD_SPECS
