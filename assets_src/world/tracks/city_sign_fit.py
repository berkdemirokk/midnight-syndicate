"""sign_fit entries (build_layout.py `sign_fit.bays`) for the Taksim and Nisantasi families, computed from their facade plans
(kit_istanbul_modular/city_plan.py): per anchor_sign_NN the free fascia width, the sign's foot height `z` (the band's lower edge) and
`gh` such that the layout's height limit equals the band height. Plain Python."""
import os
import sys

KIT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "kit_istanbul_modular")
sys.path.insert(0, KIT)
import city_plan  # noqa: E402
import specs_modular  # noqa: E402


def anchor_fascias(sp):
    """[(width, v0, v1)] of the fascias that carry an anchor_sign_NN, in the order build_city numbers them (front face first)."""
    plan = city_plan.PLANS[sp["family"]](sp)
    return [(i["u1"] - i["u0"], i["v0"], i["v1"]) for i in plan["items"] if i["k"] == "fascia" and i.get("anchor")]


def sign_fit_bays(prefixes=("bld_tk", "bld_ns")):
    out = {}
    for sp in specs_modular.SPECS:
        if sp["id"] not in prefixes:
            continue
        fas = anchor_fascias(sp)
        if not fas:
            continue
        z = round(min(f[1] for f in fas) + 0.03, 3)
        band = min(f[2] - f[1] for f in fas)
        out["%s_%s" % (sp["id"], sp["variant"])] = {"gh": round(z + band - 0.08, 3), "z": z, "free": [round(f[0], 3) for f in fas]}
    return out
