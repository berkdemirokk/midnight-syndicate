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
