#!/usr/bin/env python3
"""Ship the modular Istanbul kit: py -3.10 assets_src/world/kit_istanbul_modular/ship_modular.py [--impostors] [--only id [id ...]]
--only copies and registers just the named blocks (GLBs, impostor atlases) plus the shared catalog.json / materials.json / report.json,
so the shipped files of every other block stay byte-identical (bld_dd_* were shipped this way).
out/ -> game/assets/world/yildirim/kit (GLBs, catalog.json, materials.json flat; impostor PNGs only in
kits/buildings/textures/, where MaterialLibrary._impostor reads them). Every file is registered in ASSET_MANIFEST.json
(generated:blender, project-owned; the plaster materials name their CC0 Poly Haven sets in materials.json). Re-runnable."""
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools"))
import asset_factory  # noqa: E402

OUT = os.path.join(HERE, "out")
DST = os.path.join(REPO, "game", "assets", "world", "yildirim", "kit")
BTEX = os.path.join(REPO, "game", "assets", "world", "kits", "buildings", "textures")
MANIFEST = os.path.join(REPO, "ASSET_MANIFEST.json")


def reg(path, kind, source="generated:blender"):
    rel = os.path.relpath(path, REPO).replace("\\", "/")
    ident = "yildirim_kit_" + "".join(c if c.isalnum() else "_" for c in rel[len("game/assets/world/"):]).strip("_")
    argv = ["--root", REPO, "--manifest", MANIFEST, "register", "--id", ident, "--kind", kind, "--path", rel,
            "--source", source, "--license", "project-owned",
            "--notes", "Modular Istanbul residential kit (assets_src/world/kit_istanbul_modular)"]
    if kind == "model":
        argv += ["--materials", "0"]
    if asset_factory.main(argv) != 0:
        raise SystemExit("register failed: " + rel)


def ship_impostors():
    """Only the impostor atlases (after py -3.10 impostor_facade.py), without touching the GLBs."""
    for name in sorted(os.listdir(os.path.join(OUT, "textures"))):
        if name.startswith("impostor_"):
            shutil.copy2(os.path.join(OUT, "textures", name), os.path.join(BTEX, name))
            ensure_vram_import(os.path.join(BTEX, name))
            reg(os.path.join(BTEX, name), "texture", "generated:python")


SHARED = ("catalog.json", "materials.json", "report.json")


def ensure_vram_import(png):
    """A new impostor PNG gets the VRAM-compressed import of the shipped tk_a1 atlas of the same kind (mode 2, mipmaps,
    size_limit 1024) before Godot first sees it: Godot's default is lossless, which fails test_memory_diet and
    test_mobile_readiness. An existing .import is left alone (texture_diet.py owns those)."""
    imp = png + ".import"
    if os.path.exists(imp):
        return
    kind = "emissive" if png.endswith("_emissive.png") else "basecolor"
    tpl = open(os.path.join(BTEX, "impostor_bld_tk_a1_%s.png.import" % kind), encoding="utf-8").read()
    params = tpl[tpl.index("[params]"):]
    res = "res://" + os.path.relpath(png, os.path.join(REPO, "game")).replace("\\", "/")
    head = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="%s"\n\n' % res
    with open(imp, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(head + params)


def main():
    only = sys.argv[sys.argv.index("--only") + 1:] if "--only" in sys.argv else []
    if "--impostors" in sys.argv:
        ship_impostors()
        return
    os.makedirs(os.path.join(DST, "textures"), exist_ok=True)
    for name in sorted(os.listdir(OUT)):
        full = os.path.join(OUT, name)
        if os.path.isdir(full):
            continue
        if only and name not in SHARED and not any(name == i + ".glb" for i in only):
            continue
        shutil.copy2(full, os.path.join(DST, name))
        reg(os.path.join(DST, name), "model" if name.endswith(".glb") else "generated")
    for name in sorted(os.listdir(os.path.join(OUT, "textures"))):
        if only and not any(name.startswith("impostor_" + i + "_") for i in only):
            continue
        if name.startswith("impostor_"):   # one copy, where MaterialLibrary._impostor reads it (catalog impostor_textures points there)
            shutil.copy2(os.path.join(OUT, "textures", name), os.path.join(BTEX, name))
            ensure_vram_import(os.path.join(BTEX, name))
            reg(os.path.join(BTEX, name), "texture", "generated:python")   # painted by impostor_facade.py
        else:
            shutil.copy2(os.path.join(OUT, "textures", name), os.path.join(DST, "textures", name))
            reg(os.path.join(DST, "textures", name), "texture")
    cat = os.path.join(DST, "catalog.json")
    text = open(cat, encoding="utf-8", newline="").read().replace('"textures/impostor_', '"../../kits/buildings/textures/impostor_')
    open(cat, "w", encoding="utf-8", newline="").write(text)
    reg(cat, "generated")          # the path rewrite changed the bytes after the first registration


if __name__ == "__main__":
    main()
