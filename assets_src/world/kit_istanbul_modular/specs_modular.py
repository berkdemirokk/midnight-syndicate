"""Parameter sets of the modular Istanbul kit, shared by build_modular.py (Blender) and impostor_facade.py (plain Python)."""

FH = 3.0                                # storey height
SHOPS = {   # awning materials (stripe pair), shutter kind, interior card
    "bakkal": (("M_Apt_AwningGreen", "M_Plaster_Apt_Cream"), False, 0),
    "kahvehane": (("M_Apt_AwningBlue", "M_Plaster_Apt_Cream"), False, 1),
    "firin": (("M_Awning_Red", "M_Plaster_Apt_Cream"), False, 0),
    "oto": (("M_Apt_AwningOchre", "M_Apt_AwningOchre"), True, 3),
    "mixed": (("M_Awning_Teal", "M_Plaster_Apt_Cream"), False, 2),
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

# ---- district families (q85): same generator, new parameters.
#   stone=True: stone ashlar walls, string courses in the trim stone instead of the exposed concrete frame, corner quoins,
#               a stepped cornice and pedimented window heads (Taksim commercial and hotel blocks, Nisantasi limestone).
#   bal "w": French balcony (full-height window, shallow wrought-iron railing). Shop kinds below without awnings.
SHOPS.update({
    "boutique": (("M_SignBand", "M_SignBand"), False, 2),     # tall glass, warm boutique card, no awning
    "otel": (("M_SignBand", "M_SignBand"), False, 1),         # hotel lobby: glass doors under a flat stone canopy
    "magaza": (("M_Apt_AwningNavy", "M_Plaster_Apt_Cream"), False, 2),
    "atolye": (("M_Apt_RollerBlue", "M_Apt_RollerBlue"), True, 3),   # car workshop, roller door rolled up over the bay
    "atolye_k": (("M_Apt_RollerGrey", "M_Apt_RollerGrey"), True, 3),  # workshop with the roller door shut
})
NO_AWNING = {"shato", "boutique", "otel", "atolye", "atolye_k"}
ROLLER = {"atolye": 2.9, "atolye_k": 0.0}   # roller door bottom edge, metres above the pavement


def shop_top(kind, GH):
    """Head of the shop opening: workshops take the whole tall ground floor, the SHATO front its double-height fascia."""
    if kind in ROLLER:
        return GH - 0.75
    return 2.95 if kind == "shato" else 3.05


SPECS += [
    # TAKSIM: historic commercial stone blocks (tk_a, tk_b), hotels (tk_c), stone office and shop blocks (tk_d)
    dict(id="bld_tk", variant="a1", name="TK A1 six storeys sand ashlar, pedimented windows, two shop fronts", F=6, W=14.0, D=15.0, N=4, GH=4.6,
         wall="M_Stone_Ashlar_Sand", trim="M_Stone_Trim_Pale", base="M_Stone_Ashlar_Grey", lobby="C", shop=["magaza", "kahvehane"],
         bal=["....", ".ww.", "....", ".ww.", "...."], roof="flat", tanks=1, dishes=0, ac=1, stair=True, stone=True),
    dict(id="bld_tk", variant="a2", name="TK A2 seven storeys grey ashlar, iron balconies, wide shop", F=7, W=12.6, D=14.0, N=3, GH=4.6,
         wall="M_Stone_Ashlar_Grey", trim="M_Stone_Trim_Pale", base="M_Stone_Ashlar_Grey", lobby="L", shop=["magaza"],
         bal=["w.w", "...", "w.w", "...", "w.w", "..."], roof="flat", tanks=1, dishes=1, ac=1, stair=True, stone=True),
    dict(id="bld_tk", variant="b1", name="TK B1 five storeys old weathered stone, cumba bay, tiled roof, bakery", F=5, W=11.4, D=13.0, N=3, GH=4.2,
         wall="M_Stone_Old", trim="M_Stone_Trim_Pale", base="M_Stone_Ashlar_Grey", lobby="R", shop=["firin"],
         bal=[".b.", ".b.", ".b.", ".b."], roof="hip", tanks=0, dishes=1, ac=1, stair=False, stone=True),
    dict(id="bld_tk", variant="b2", name="TK B2 five storeys sand stone, French balconies, tiled roof, kahvehane", F=5, W=10.4, D=13.0, N=3, GH=4.2,
         wall="M_Stone_Ashlar_Sand", trim="M_Stone_Trim_Pale", base="M_Stone_Old", lobby="L", shop=["kahvehane"],
         bal=["www", "...", "www", "..."], roof="hip", tanks=0, dishes=0, ac=2, stair=False, stone=True),
    dict(id="bld_tk", variant="c1", name="TK C1 seven storeys hotel, grey stone base, sand upper floors, lobby canopy", F=7, W=17.6, D=16.0, N=5, GH=5.2,
         wall="M_Stone_Ashlar_Sand", trim="M_Stone_Trim_Pale", base="M_Stone_Ashlar_Grey", lobby="C", shop=["otel", "boutique"],
         bal=[".....", ".w.w.", ".....", ".w.w.", ".....", "wwwww"], roof="flat", tanks=2, dishes=0, ac=0, stair=True, stone=True, ped=False),
    dict(id="bld_tk", variant="c2", name="TK C2 seven storeys hotel, pale limestone, balconied top floor", F=7, W=16.6, D=15.0, N=5, GH=5.2,
         wall="M_Stone_Limestone", trim="M_Stone_Trim_Pale", base="M_Stone_Ashlar_Grey", lobby="R", shop=["otel"],
         bal=[".....", "w.w.w", ".....", "w.w.w", ".....", "wwwww"], roof="flat", tanks=2, dishes=0, ac=0, stair=True, stone=True, ped=False),
    dict(id="bld_tk", variant="d1", name="TK D1 six storeys stone office block, wide shop front", F=6, W=15.6, D=16.0, N=5, GH=4.8,
         wall="M_Stone_Ashlar_Grey", trim="M_Stone_Trim_Pale", base="M_Stone_Old", lobby="L", shop=["magaza"],
         bal=[".....", ".....", ".....", ".....", "....."], roof="flat", tanks=1, dishes=1, ac=2, stair=True, stone=True),
    dict(id="bld_tk", variant="d2", name="TK D2 seven storeys sand stone, shop and boutique", F=7, W=13.2, D=15.0, N=4, GH=4.8,
         wall="M_Stone_Ashlar_Sand", trim="M_Stone_Trim_Pale", base="M_Stone_Ashlar_Grey", lobby="C", shop=["mixed", "boutique"],
         bal=["....", "w..w", "....", "w..w", "....", "...."], roof="flat", tanks=1, dishes=1, ac=1, stair=True, stone=True),
    dict(id="bld_tk", variant="b3", name="TK B3 narrow five storeys old stone infill, tiled roof, bakery", F=5, W=8.2, D=12.0, N=2, GH=4.2,
         wall="M_Stone_Old", trim="M_Stone_Trim_Pale", base="M_Stone_Ashlar_Grey", lobby="L", shop=["firin"],
         bal=["w.", "..", ".w", ".."], roof="hip", tanks=0, dishes=1, ac=1, stair=False, stone=True),
    # NISANTASI: limestone luxury residential, French and iron balconies, cumba bays, boutiques with warm interiors
    dict(id="bld_ns", variant="a1", name="NS A1 six storeys limestone, French balconies, two boutiques", F=6, W=13.6, D=15.0, N=4, GH=4.4,
         wall="M_Stone_Limestone", trim="M_Stone_Trim_Pale", base="M_Stone_Ashlar_Grey", lobby="C", shop=["boutique", "boutique"],
         bal=["wwww", "wwww", "wwww", "wwww", "...."], roof="flat", tanks=0, dishes=0, ac=0, stair=True, stone=True),
    dict(id="bld_ns", variant="a2", name="NS A2 five storeys limestone, central cumba, boutique", F=5, W=12.0, D=14.0, N=3, GH=4.4,
         wall="M_Stone_Limestone", trim="M_Stone_Trim_Pale", base="M_Stone_Ashlar_Sand", lobby="L", shop=["boutique"],
         bal=["wbw", "wbw", "wbw", "w.w"], roof="hip", tanks=0, dishes=0, ac=0, stair=False, stone=True),
    dict(id="bld_ns", variant="b1", name="NS B1 six storeys sand stone, open iron balconies, cafe", F=6, W=12.8, D=15.0, N=4, GH=4.4,
         wall="M_Stone_Ashlar_Sand", trim="M_Stone_Trim_Pale", base="M_Stone_Ashlar_Grey", lobby="R", shop=["kahvehane"],
         bal=["oooo", "w..w", "oooo", "w..w", "oooo"], roof="flat", tanks=0, dishes=0, ac=1, stair=True, stone=True),
    dict(id="bld_ns", variant="b2", name="NS B2 five storeys limestone, twin cumba bays, boutique", F=5, W=14.4, D=14.0, N=4, GH=4.4,
         wall="M_Stone_Limestone", trim="M_Stone_Trim_Pale", base="M_Stone_Ashlar_Grey", lobby="C", shop=["boutique", "magaza"],
         bal=["b..b", "bwwb", "b..b", "bwwb"], roof="hip", tanks=0, dishes=0, ac=0, stair=False, stone=True),
    dict(id="bld_ns", variant="c1", name="NS C1 seven storeys pale render with stone trims, glass balconies, boutique", F=7, W=12.4, D=15.0, N=3, GH=4.4,
         wall="M_Plaster_Apt_Cream", trim="M_Stone_Trim_Pale", base="M_Stone_Limestone", lobby="L", shop=["boutique"],
         bal=["w.w", "g.g", "w.w", "g.g", "w.w", "www"], roof="flat", tanks=1, dishes=0, ac=1, stair=True, stone=True),
    dict(id="bld_ns", variant="c2", name="NS C2 six storeys grey ashlar, French balconies, boutique and cafe", F=6, W=15.2, D=15.0, N=5, GH=4.4,
         wall="M_Stone_Ashlar_Grey", trim="M_Stone_Trim_Pale", base="M_Stone_Limestone", lobby="C", shop=["boutique", "kahvehane"],
         bal=["w.w.w", ".w.w.", "w.w.w", ".w.w.", "wwwww"], roof="flat", tanks=0, dishes=0, ac=0, stair=True, stone=True),
    dict(id="bld_ns", variant="d1", name="NS D1 five storeys old limestone, cumba and tiled roof, boutique", F=5, W=11.0, D=13.0, N=3, GH=4.2,
         wall="M_Stone_Old", trim="M_Stone_Trim_Pale", base="M_Stone_Limestone", lobby="R", shop=["boutique"],
         bal=["b.w", "b.w", "b.w", "b.."], roof="hip", tanks=0, dishes=0, ac=0, stair=False, stone=True),
    dict(id="bld_ns", variant="d2", name="NS D2 six storeys sand stone, iron balconies, boutique", F=6, W=13.0, D=14.0, N=4, GH=4.4,
         wall="M_Stone_Ashlar_Sand", trim="M_Stone_Trim_Pale", base="M_Stone_Limestone", lobby="L", shop=["boutique"],
         bal=["o..o", "wwww", "o..o", "wwww", "o..o"], roof="flat", tanks=0, dishes=0, ac=0, stair=True, stone=True),
    dict(id="bld_ns", variant="d3", name="NS D3 narrow five storeys limestone infill, cumba, boutique", F=5, W=8.6, D=13.0, N=2, GH=4.4,
         wall="M_Stone_Limestone", trim="M_Stone_Trim_Pale", base="M_Stone_Ashlar_Grey", lobby="R", shop=["boutique"],
         bal=["bw", "bw", "bw", "ww"], roof="flat", tanks=0, dishes=0, ac=0, stair=False, stone=True),
    # DOLAPDERE: car workshops (dd_f), old brick and stone blocks (dd_g), weathered apartman over workshops (dd_h)
    dict(id="bld_dd", variant="f1", name="DD F1 two storeys brick workshop, roller door", F=2, W=14.0, D=16.0, N=4, GH=4.8,
         wall="M_Brick_Workshop", trim="M_Concrete_Smooth", base="M_Concrete_Stained", lobby="L", shop=["atolye"],
         bal=["...."], roof="flat", tanks=1, dishes=1, ac=2, stair=True),
    dict(id="bld_dd", variant="f2", name="DD F2 three storeys workshop, open and shut roller doors", F=3, W=16.0, D=16.0, N=4, GH=4.8,
         wall="M_Brick_Old", trim="M_Concrete_Smooth", base="M_Concrete_Stained", lobby="C", shop=["atolye", "atolye_k"],
         bal=["....", "...."], roof="flat", tanks=2, dishes=1, ac=3, stair=True),
    dict(id="bld_dd", variant="f3", name="DD F3 two storeys rendered workshop, shut roller door", F=2, W=13.0, D=14.0, N=4, GH=4.8,
         wall="M_Plaster_Apt_Grey", trim="M_Concrete_Smooth", base="M_Brick_Workshop", lobby="R", shop=["atolye_k"],
         bal=["o..o"], roof="flat", tanks=1, dishes=2, ac=2, stair=True),
    dict(id="bld_dd", variant="g1", name="DD G1 four storeys old brick block, open balconies, oto yedek parca", F=4, W=11.0, D=13.0, N=3, GH=4.0,
         wall="M_Brick_Old", trim="M_Stone_Trim_Pale", base="M_Stone_Old", lobby="R", shop=["oto"],
         bal=[".o.", "...", ".o."], roof="hip", tanks=0, dishes=2, ac=2, stair=False, stone=True),
    dict(id="bld_dd", variant="g2", name="DD G2 five storeys weathered stone block, workshop below", F=5, W=12.4, D=14.0, N=3, GH=4.6,
         wall="M_Stone_Old", trim="M_Stone_Trim_Pale", base="M_Brick_Workshop", lobby="L", shop=["atolye"],
         bal=["...", "o.o", "...", "o.o"], roof="flat", tanks=2, dishes=2, ac=3, stair=True, stone=True),
    dict(id="bld_dd", variant="h1", name="DD H1 six storeys brick-infill apartman, workshop below", F=6, W=11.6, D=14.0, N=3, GH=4.6,
         wall="M_Brick_Workshop", trim="M_Plaster_Apt_Grey", base="M_Concrete_Stained", lobby="L", shop=["atolye_k"],
         bal=["o.o", "...", "o.o", "...", "o.o"], roof="flat", tanks=2, dishes=3, ac=4, stair=True),
    dict(id="bld_dd", variant="h2", name="DD H2 five storeys ochre apartman, parts shop with shutter", F=5, W=10.8, D=14.0, N=3, GH=4.0,
         wall="M_Plaster_Apt_Ochre", trim="M_Plaster_Apt_Grey", base="M_Brick_Workshop", lobby="R", shop=["oto"],
         bal=["ooo", "...", "ooo", "..."], roof="flat", tanks=2, dishes=3, ac=3, stair=True),
]
