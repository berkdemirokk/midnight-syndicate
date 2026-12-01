#!/usr/bin/env python3
"""Ship the container terminal kit (build_port.py): py -3.10 assets_src/world/kit_harbour_wharf/ship_port.py
GLBs go to game/assets/world/kits/istanbul (loaded by game/world/city_01/wharf_port.gd), each registered in ASSET_MANIFEST.json,
and the new flat-colour material names are added to game/assets/world/kits/props/materials.json (MaterialLibrary resolves by name).
Re-runnable."""
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
import ship_harbour  # noqa: E402

KITS = os.path.join(REPO, "game", "assets", "world", "kits")


def hex_rgb(h):
    h = h.lstrip("#")
    return [round(int(h[i:i + 2], 16) / 255.0, 3) for i in (0, 2, 4)]


def main():
    out = os.path.join(HERE, "out_port")
    ist = os.path.join(KITS, "istanbul")
    for name in sorted(os.listdir(out)):
        if name.endswith(".glb"):
            shutil.copy2(os.path.join(out, name), os.path.join(ist, name))
            ship_harbour.reg(os.path.join(ist, name), "model")
    # the layout's own quay cranes (catalog id harbour_crane_sts) get the same repaint: same geometry, no black machinery roof
    for src, dst in (("prop_port_sts.glb", "prop_harbour_crane_sts.glb"), ("prop_port_sts_lod1.glb", "prop_harbour_crane_sts_lod1.glb")):
        shutil.copy2(os.path.join(out, src), os.path.join(ist, dst))
        ship_harbour.reg(os.path.join(ist, dst), "model")
    tex_out = os.path.join(out, "textures")
    for name in sorted(os.listdir(tex_out)) if os.path.isdir(tex_out) else []:
        shutil.copy2(os.path.join(tex_out, name), os.path.join(KITS, "props", name))
        ship_harbour.reg(os.path.join(KITS, "props", name), "texture")
    path = os.path.join(KITS, "props", "materials.json")
    doc = json.load(open(path, encoding="utf-8"))
    for name, d in json.load(open(os.path.join(out, "materials.json"), encoding="utf-8")).items():
        doc["materials"][name] = {"base_color": hex_rgb(d["base"]), "roughness": d["roughness"], "metallic": d["metallic"],
                                  "emission_color": None, "emission_strength": 0.0, "texture": None, "uv_tiling_m": 1.0,
                                  "source": "flat colour"}
    # the terminal's container colours were near black from the road (navy 0.05/0.14/0.30 at daylight albedo 0.6): lift them to weathered paint
    for name, rgb in (("M_Container_Blue", [0.17, 0.29, 0.46]), ("M_Container_Green", [0.16, 0.36, 0.24]),
                      ("M_Container_Grey", [0.5, 0.51, 0.52]), ("M_Container_Red", [0.52, 0.15, 0.1])):
        doc["materials"][name]["base_color"] = rgb
        doc["materials"][name]["textures"] = {"basecolor": "game/assets/world/kits/props/container_ribs_basecolor.png",
                                              "normal": "game/assets/world/kits/props/container_ribs_normal.png"}
    json.dump(doc, open(path, "w", encoding="utf-8"), indent=2)
    ship_harbour.reg(path, "generated", "world_world_kits_props_materials")


if __name__ == "__main__":
    main()
