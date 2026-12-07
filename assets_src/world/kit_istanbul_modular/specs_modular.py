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
    "lastik": (("M_Apt_AwningBlue", "M_Plaster_Apt_Cream"), False, 0),     # tyre shop (bld_dd_g3)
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

# ----------------------------------------------------------------------------- Taksim (bld_tk_*) and Nisantasi (bld_ns_*) families
# Plans come from city_plan.PLANS[family](spec); geometry from city_families.py, impostor painting from impostor_facade.py.
# New materials (name -> base hex, roughness, impostor tint, CC0 set already in the repo or None, uv tile m); shared by build_modular (NEW) and the painter.
CITY_MATS = {
    "M_Plaster_Limestone": ("#EADFC6", 0.8, "#B9AE94", "plastered_wall_02", 2.2),
    "M_Plaster_Stucco_Cream": ("#F2EAD6", 0.8, "#C4BBA4", "white_stucco_02", 2.2),
    "M_Plaster_Stucco_Sand": ("#E8D7B2", 0.82, "#B9A982", "white_stucco_02", 2.2),
    "M_Plaster_Stone_White": ("#F4EFE2", 0.78, "#CFC9BA", "white_stucco_02", 2.2),
    "M_Plaster_Greige": ("#D2CBBB", 0.85, "#9E9888", "grey_plaster_02", 2.2),
    "M_Stone_Travertine": ("#E6D4AF", 0.62, "#BBA880", "marble_01", 2.6),
    "M_Floor_Polished": ("#D6D2C8", 0.18, "#8E8B84", "marble_01", 2.0),
    "M_Roof_Zinc": ("#8A98A4", 0.5, "#6F7B85", "blue_metal_plate", 1.0),
    "M_Iron_Black": ("#1D1E22", 0.45, "#1D1E22", None, 1.0),
    "M_Brass": ("#B88A3A", 0.35, "#B88A3A", None, 1.0),
    "M_Metal_Dark": ("#2B2E33", 0.45, "#2B2E33", None, 1.0),
    "M_Door_Dark": ("#1F2A2C", 0.4, "#1F2A2C", None, 1.0),
    "M_Awn_Navy": ("#1E2B4A", 0.9, "#1E2B4A", None, 1.0),
    "M_Awn_Burgundy": ("#6B1F2E", 0.9, "#6B1F2E", None, 1.0),
    "M_Awn_Cream": ("#E8DEC4", 0.9, "#BDB59C", None, 1.0),
    "M_Awn_Black": ("#1B1B1D", 0.9, "#1B1B1D", None, 1.0),
    "M_Mannequin": ("#D9D3C7", 0.6, "#D9D3C7", None, 1.0),
    "M_Car_Silver": ("#B9BEC4", 0.28, "#B9BEC4", None, 1.0),
    "M_Car_Blue": ("#1D3A66", 0.25, "#1D3A66", None, 1.0),
    "M_Car_Glass": ("#10161C", 0.1, "#10161C", None, 1.0),
    # emissive (the engine builds M_Neon_* / M_Lamp_* with its neon shader): warm lobby light, lit interior walls, sign letters
    "M_Lamp_Warm": ("#FFC27A", 0.6, "#FFC27A", None, 1.0),
    "M_Lamp_Interior": ("#B8793F", 0.8, "#B8793F", None, 1.0),
    "M_Neon_Letters_Warm": ("#FFD08A", 0.5, "#FFD08A", None, 1.0),
    "M_Neon_Letters_Gold": ("#FFBE55", 0.5, "#FFBE55", None, 1.0),
}
CITY_EMIT = {"M_Lamp_Warm": ("#FFC27A", 4.0), "M_Lamp_Interior": ("#FFAA5E", 1.3), "M_Neon_Letters_Warm": ("#FFD08A", 5.5),
             "M_Neon_Letters_Gold": ("#FFBE55", 5.5)}
CITY_METAL = {"M_Roof_Zinc": 0.3, "M_Iron_Black": 0.4, "M_Brass": 0.7, "M_Metal_Dark": 0.5, "M_Car_Silver": 0.7, "M_Car_Blue": 0.6}

SHOPS.update({   # Taksim and Nisantasi shop kinds: (awning stripe pair, roll shutter, interior card 0 goods 1 cafe 2 boutique 3 bar)
    "eczane": (("M_Awning_Teal", "M_Plaster_Apt_Cream"), False, 2), "optik": (("M_Awn_Navy", "M_Awn_Cream"), False, 2),
    "gazete": (("M_Awning_Red", "M_Plaster_Apt_Cream"), False, 0), "pastane": (("M_Awn_Burgundy", "M_Awn_Cream"), False, 1),
    "doner": (("M_Awning_Red", "M_Plaster_Apt_Cream"), False, 1), "sigorta": (("M_Awn_Navy", "M_Awn_Navy"), False, 2),
    "saat": (("M_Awn_Black", "M_Awn_Cream"), False, 0), "simit": (("M_Apt_AwningOchre", "M_Plaster_Apt_Cream"), False, 0),
    "cicek": (("M_Apt_AwningGreen", "M_Plaster_Apt_Cream"), False, 0), "kuafor": (("M_Awn_Black", "M_Awn_Black"), False, 2),
    "butik": (("M_Awn_Cream", "M_Awn_Cream"), False, 2), "kuyum": (("M_Awn_Black", "M_Awn_Black"), False, 2),
    "parfum": (("M_Awn_Navy", "M_Awn_Cream"), False, 2), "atelier": (("M_Awn_Burgundy", "M_Awn_Burgundy"), False, 2),
    "lobby": (("M_Awn_Black", "M_Awn_Black"), False, 2),
})

TK_SPECS = [
    dict(id="bld_tk", variant="a1", family="tkstone", name="A1 seven-storey pre-1950 limestone apartment, rusticated ground floor, cast-iron balconies on floors 1 and 5, shutters, cornice, eczane and optik",
         F=7, W=10.8, D=14.0, N=3, GH=4.6, FH=3.4, wall="M_Plaster_Limestone", trim="M_Plaster_Stone_White", base="M_Stone_Ashlar",
         shutter="M_Paint_Shutter_Green", ground=["shop:eczane", "door", "shop:optik"], rows=["FFF", "pwp", "wjw", "pwp", "FFF", "www"],
         tanks=1, dishes=2, ac=1, chim=2),
    dict(id="bld_tk", variant="a2", family="tkstone", name="A2 six-storey narrow sand-ochre render apartment, dark stone base, individual iron balconies, gazete bayii",
         F=6, W=8.4, D=13.0, N=2, GH=4.4, FH=3.4, wall="M_Plaster_Apt_Ochre", trim="M_Plaster_Stone_White", base="M_Stone_Dark",
         shutter="M_Paint_Door_Blue", ground=["door", "shop:gazete"], rows=["ff", "pp", "ff", "pp", "jj"],
         tanks=1, dishes=1, ac=1, chim=1),
    dict(id="bld_tk", variant="a3", family="tkstone", name="A3 seven-storey greige apartment, four bays, balconies on the two middle bays, pastane and doner evi",
         F=7, W=13.0, D=14.0, N=4, GH=4.8, FH=3.4, wall="M_Plaster_Greige", trim="M_Plaster_Stone_White", base="M_Stone_Ashlar",
         shutter="M_Paint_Shutter_Green", ground=["shop:pastane", "door", "shop:doner"],
         rows=["wFFw", "pjjp", "wwww", "wFFw", "pjjp", "wwww"], tanks=2, dishes=2, ac=2, chim=2),
    dict(id="bld_tk", variant="b1", family="tkslab", name="B1 nine-storey modernist travertine slab, ribbon windows with brise-soleil slabs, arcade shops (sigorta, saat, simit)",
         F=9, W=21.0, D=15.0, GH=4.8, FH=3.3, wall="M_Stone_Travertine", trim="M_Plaster_Stone_White", base="M_Stone_Dark",
         ground=["shop:sigorta", "shop:saat", "door", "shop:simit"], fins=3, PE=0.6, side_pitch=4.2, side_w=0.6,
         tanks=2, dishes=3, ac=0),
    dict(id="bld_tk", variant="c1", family="tkhotel", name="C1 eleven-storey hotel block, three-storey podium, lit lobby canopy, KUZEY YILDIZI OTELI crown sign",
         W=26.0, D=18.0, Wt=17.6, tx=4.2, Nt=7, GH=5.4, FHp=3.0, Fp=3, Ft=8, FHt=3.1, lobby_w=8.4, shops=["pastane", "optik"],
         wall="M_Plaster_Stone_White", trim="M_Stone_Travertine", base="M_Stone_Dark", sign="KUZEY YILDIZI OTELİ", F=11, FH=3.1,
         tanks=2, dishes=2, ac=0, side_pitch=5.6, side_w=0.7),
    dict(id="bld_tk", variant="c2", family="tkhotel", name="C2 ten-storey hotel block, podium, lit lobby canopy, TEPE PALAS OTEL crown sign",
         W=22.0, D=17.0, Wt=15.2, tx=3.4, Nt=6, GH=5.4, FHp=3.0, Fp=3, Ft=7, FHt=3.2, lobby_w=7.2, shops=["kuafor", "cicek"],
         wall="M_Plaster_Greige", trim="M_Plaster_Stone_White", base="M_Stone_Dark", sign="TEPE PALAS OTEL", F=10, FH=3.2,
         tanks=1, dishes=2, ac=0, side_pitch=4.4, side_w=0.7),
]

NS_SPECS = [
    dict(id="bld_ns", variant="a1", family="nsbelle", name="A1 six-storey Belle-Epoque cream stucco apartment, 4 m boutique windows, recessed entrance, wrought-iron balconies, dentil cornice, mansard attic",
         F=6, W=12.0, D=14.0, N=3, GH=4.9, FH=3.5, wall="M_Plaster_Stucco_Cream", trim="M_Plaster_Stone_White", base="M_Plaster_Limestone",
         ground=["shop:butik:4.0", "door", "shop:kuyum:4.0"], rows=["FFF", "pwp", "jwj", "pwp", "www"], mans_h=2.7, dishes=1, chim=2),
    dict(id="bld_ns", variant="a2", family="nsbelle", name="A2 five-storey sand stucco apartment, individual wrought-iron balconies, parfum and butik, mansard attic",
         F=5, W=10.4, D=13.5, N=3, GH=4.7, FH=3.4, wall="M_Plaster_Stucco_Sand", trim="M_Plaster_Stone_White", base="M_Plaster_Limestone",
         ground=["shop:parfum", "door", "shop:butik"], rows=["fff", "pwp", "jwj", "www"], mans_h=2.5, dishes=1, chim=2),
    dict(id="bld_ns", variant="a3", family="nsbelle", name="A3 six-storey limestone apartment, four bays with angled bays on floors 1-3, atelier and butik, mansard attic",
         F=6, W=13.6, D=14.0, N=4, GH=5.0, FH=3.5, wall="M_Plaster_Limestone", trim="M_Plaster_Stone_White", base="M_Plaster_Stucco_Cream",
         ground=["shop:atelier:4.0", "door", "shop:butik:4.0"], rows=["wbbw", "wbbw", "wbbw", "pwwp", "wwww"], mans_h=2.8, dishes=2, chim=2),
    dict(id="bld_ns", variant="b1", family="nsdeco", name="B1 seven-storey Art Deco corner block with a chamfered corner, piers, window triples, stepped crown, shops on both streets",
         F=7, W=17.0, D=15.0, chamfer=3.2, GH=4.6, FH=3.4, wall="M_Plaster_Stucco_Cream", trim="M_Stone_Travertine", base="M_Stone_Dark",
         spand="M_Metal_Dark", ground=["shop:butik", "door", "shop:saat"], corner_shop="kuyum", right_shop="parfum", dishes=1, side_pitch=3.5),
    dict(id="bld_ns", variant="a4", family="nsbelle", name="A4 five-storey greige Belle-Epoque apartment, continuous wrought-iron balcony on the first floor, kuyum and parfum boutiques, mansard attic",
         F=5, W=11.2, D=13.5, N=3, GH=4.8, FH=3.5, wall="M_Plaster_Greige", trim="M_Plaster_Stone_White", base="M_Plaster_Stucco_Cream",
         ground=["shop:kuyum:3.6", "door", "shop:parfum:3.6"], rows=["FFF", "pwp", "www", "jwj"], mans_h=2.6, dishes=1, chim=2),
    dict(id="bld_ns", variant="b2", family="nsdeco", name="B2 six-storey Art Deco corner block, sand stucco with travertine piers, small chamfer, atelier and butik",
         F=6, W=14.6, D=14.0, chamfer=2.8, GH=4.5, FH=3.4, wall="M_Plaster_Stucco_Sand", trim="M_Stone_Travertine", base="M_Stone_Dark",
         spand="M_Metal_Dark", ground=["shop:atelier", "door", "shop:butik"], corner_shop="butik", right_shop="kuyum", dishes=1, side_pitch=3.5),
    dict(id="bld_ns", variant="s1", family="nsshow", name="S1 Hunkar Motor Salonu luxury car showroom, 12 m glass front, two cars on a polished floor, office floor above, gold name letters",
         F=2, W=12.0, D=14.0, GH=5.6, FH=3.9, ZE=9.5, wall="M_Plaster_Stucco_Cream", trim="M_Plaster_Stone_White", base="M_Stone_Dark",
         spand="M_Metal_Dark", sign="HÜNKAR MOTOR SALONU", dishes=0),
]
SPECS += TK_SPECS + NS_SPECS

# Nisantasi landmark (one instance on the track): corner limestone mansion block with a domed corner turret.
# family "nslandmark": chamfered corner (right front), arched boutique ground floor on a rusticated base, piano nobile with a continuous
# wrought-iron balcony, FHs = storey heights of floors 1..F-1, ground tokens per street face, mansard attic and an octagonal drum with a zinc dome.
NS_LANDMARK = [
    dict(id="bld_ns", variant="l1", family="nslandmark",
         name="L1 Beyaz Konak: seven-storey corner limestone mansion block, rusticated base with tall arched boutique windows, deep reveals, wrought balconies on the piano nobile, mansard attic and a domed octagonal corner turret",
         F=7, W=20.4, D=18.0, chamfer=4.4, GH=5.6, FHs=[4.4, 3.8, 3.7, 3.6, 3.4, 3.2], crown=4.75,
         wall="M_Plaster_Limestone", trim="M_Plaster_Stone_White", base="M_Stone_Ashlar", spand="M_Metal_Dark",
         ground_front=["shop:butik", "shop:parfum", "door", "shop:kuyum"], ground_right=["shop:atelier", "shop:butik", "door"], corner_shop="kuyum",
         mans_h=3.0, dishes=0, chim=2, side_pitch=6.0, side_w=0.6),
]
SPECS += NS_LANDMARK

# ----------------------------------------------------------------------------- Dolapdere identity variants (bld_dd_f4, f5, g3)
# f4: shed family + court (oily forecourt dressing) + panel (hand-painted sign board on a raised parapet, par = parapet height).
# f5: family "metal" (dd_families.build_metal): metalworks hall with a sliding steel door, loading dock, sawtooth roof. HW = hall width,
#     teeth = sawtooth bays along the depth. wall = exposed brick above, base = stained render plinth.
# g3: stone family (narrow block) with tyres (tyre-shop dressing of the ground floor) and peel (flaked plaster over brick).
DD_IDENTITY = [
    dict(id="bld_dd", variant="f4", family="shed", name="F4 auto-repair workshop, two bays (open, half open) with roller shutters, oily forecourt, hand-painted sign board on a raised parapet",
         F=1, W=10.4, D=15.0, GH=4.7, bays=["o", "h"], shutters=["M_Dd_ShutterRust", "M_Dd_ShutterGrey"], wall="M_Plaster_Apt_Wash",
         trim="M_Concrete_Smooth", base="M_Concrete_Stained", roof="flat", par=2.3, tanks=1, dishes=1, ac=0, court=True, panel=True),
    dict(id="bld_dd", variant="f5", family="metal", name="F5 metalworks: brick over a stained render plinth with exposed-brick flaking, half-open sliding steel door, loading dock, sawtooth roof and smoke stack",
         F=1, W=14.8, D=17.0, GH=6.0, HW=10.4, teeth=3, wall="M_Brick_Red", trim="M_Concrete_Smooth", base="M_Plaster_Apt_Faded",
         tanks=0, dishes=1, ac=0),
    dict(id="bld_dd", variant="g3", family="stone", name="G3 narrow four-storey stone-and-plaster block, flaked sage-green render over brick, cumba on floors 2-3, tiled hip roof, tyre shop (lastik) on the ground floor",
         F=4, W=8.8, D=12.0, N=2, GH=4.0, FH=3.2, wall="M_Plaster_Apt_Sage", trim="M_Stone_Ashlar", base="M_Stone_Dark",
         lobby="L", shop=["lastik"], bal=["..", ".b", ".b"], roof="hip", tanks=0, dishes=1, ac=1, tyres=True, peel=True),
]
SPECS += DD_IDENTITY

# ----------------------------------------------------------------------------- Taksim variety (bld_tk_a4..a6)
# Appended last so every earlier spec keeps its seed index. Same widths as the Yildirim blocks they replace on the Taksim track
# (bld_apt_d1 9.6 m, d2 10.8 m, e1 13.4 m built), so the layout swaps them one for one: no shared-kit apartman left in the first row.
TK_EXTRA = [
    dict(id="bld_tk", variant="a4", family="tkstone", name="A4 six-storey narrow sand-stucco apartment, two stacked cumba bays on floors 2-4, dark stone base, kuafor",
         F=6, W=9.3, D=14.0, N=2, GH=4.4, FH=3.3, wall="M_Plaster_Stucco_Sand", trim="M_Plaster_Stone_White", base="M_Stone_Dark",
         shutter="M_Paint_Door_Blue", ground=["door", "shop:kuafor"], rows=["pp", "bb", "bb", "bb", "jj"],
         tanks=1, dishes=1, ac=1, chim=1),
    dict(id="bld_tk", variant="a5", family="tkstone", name="A5 seven-storey cream stucco apartment, travertine trim, continuous cast-iron balconies on floors 1 and 4, cicekci and simitci",
         F=7, W=10.5, D=14.0, N=3, GH=4.6, FH=3.4, wall="M_Plaster_Stucco_Cream", trim="M_Stone_Travertine", base="M_Stone_Ashlar",
         shutter="M_Paint_Shutter_Green", ground=["shop:cicek", "door", "shop:simit"], rows=["FFF", "pjp", "www", "FFF", "pwp", "jjj"],
         tanks=1, dishes=2, ac=1, chim=2),
    dict(id="bld_tk", variant="a6", family="tkstone", name="A6 six-storey red-brick apartment with limestone trim, centre cumba bays, pedimented windows, saatci and gazete bayii",
         F=6, W=13.1, D=14.0, N=4, GH=4.6, FH=3.4, wall="M_Brick_Red", trim="M_Plaster_Stone_White", base="M_Stone_Ashlar",
         shutter="M_Paint_Shutter_Green", ground=["shop:saat", "door", "shop:gazete"], rows=["pffp", "wbbw", "pbbp", "wwww", "pjjp"],
         tanks=2, dishes=2, ac=2, chim=2),
]
SPECS += TK_EXTRA
