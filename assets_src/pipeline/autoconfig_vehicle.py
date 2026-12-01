"""Batch config maker for the Unity Fan concept cars (Sketchfab, public domain by the author's statement): writes the
ingest config and the vehicle config of each car in unityfan_cars.json from the author's material names, builds the
LODs once undecimated, reads the triangles per node and sets the collapse ratios to the node budgets, then rebuilds.

Run from the repo root:  py -3.10 assets_src/pipeline/autoconfig_vehicle.py [car_id ...]
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
BLENDER = os.environ.get("BLENDER", r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe")
RULES = [  # first prefix that matches the source material name
    ("body", "M_Paint"), ("silver", "M_Paint"), ("rims", "M_Rim"), ("rubber", "M_Tire"), ("tireProtector", "M_Tire"),
    ("tire_protector", "M_Tire"), ("brakeCalipers", "M_Caliper"), ("metal_1", "M_BrakeDisc"), ("plasticShiny", "M_Glass"),
    ("glass", "M_Glass"), ("plastic", "M_Trim"), ("grill", "M_Trim"), ("Material", "M_Trim"), ("red_deco", "M_Trim"),
    ("blocker", "M_Interior"), ("chrome_StopLight", "M_LightRear"), ("taillight", "M_LightRear"),
    ("chrome_turnlight", "M_LightFront"), ("turnlights", "M_LightFront"), ("light", "M_LightFront"),
    ("headlightCovers", "M_Lens"), ("chrome", "M_Chrome"),
]
WHEEL_MATS = ["rims", "rubber", "tireProtector", "tire_protector", "brakeCalipers", "metal_1"]
BUDGET = {  # triangles per node and LOD (test_car_licensed: 90000 / 28000 / 7000 in all)
    0: {"body": 38000, "trim": 9000, "glass": 4000, "interior": 3000, "lights_front": 2500, "lights_rear": 2000, "wheel": 4000, "brake": 1000, "exhaust": 400},
    1: {"body": 11000, "trim": 3000, "glass": 1500, "interior": 1200, "lights_front": 500, "lights_rear": 500, "wheel": 650},
    2: {"body": 2600, "trim": 600, "glass": 400, "lights_front": 100, "lights_rear": 100, "wheel": 220},
}


def engine_material(name, rules=RULES):
    for prefix, target in rules:
        if name.startswith(prefix):
            return target
    raise SystemExit("no rule for source material " + name)


def blender(script, *args):
    run = subprocess.run([BLENDER, "-b", "--factory-startup", "--disable-autoexec", "-P", os.path.join(HERE, script), "--", *args],
                         cwd=ROOT, capture_output=True, text=True, errors="replace")
    return run.stdout + run.stderr


def write(path, data):
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(data, fh, indent=2)
        fh.write("\n")


def make(car):
    cid, src_dir = car["id"], car.get("src_root", "assets_src/third_party/sketchfab_unityfan/") + car["dir"]
    ingest = {"source": src_dir + "/source.glb", "out": "%s/%s-normalised.glb" % (src_dir, car["dir"]), "nose": "-Y",
              "wheel_materials": WHEEL_MATS, "wheel_objects": ["rim_", "tire_", "brakes_"], "unsubdivide_above": 14000,
              "axle_materials": car.get("axle_materials", ["rubber___tires.001", "rubber_tires", "rubber___tires"])}
    ingest.update(car.get("ingest", {}))  # per-car ingest keys (another author's names, nose, drop_materials)
    for k in ("drop", "length_m"):
        if k in car:
            ingest[k] = car[k]
    ipath = os.path.join(HERE, "ingest_configs", cid + ".json")
    write(ipath, ingest)
    out = blender("ingest_vehicle.py", ipath)
    line = next((ln for ln in out.splitlines() if ln.startswith("INGEST_REPORT ")), None)
    if line is None:
        raise SystemExit("%s: ingest failed\n%s" % (cid, out[-1500:]))
    rep = json.loads(line[len("INGEST_REPORT "):])
    rules = [tuple(r) for r in car.get("rules", [])] + RULES
    mats = {m: engine_material(m, rules) for m in rep["materials"]}
    mats.update(car.get("materials", {}))
    if "M_LightFront" not in mats.values():  # nothing glows behind the lamp glass: the glass itself is the lamp
        mats = {m: ("M_LightFront" if t == "M_Lens" else t) for m, t in mats.items()}
    by = lambda target: [m for m, t in mats.items() if t == target]
    brakes, inner, chrome = by("M_Caliper") + by("M_BrakeDisc"), by("M_Interior"), by("M_Chrome")
    cfg = {
        "car_id": cid, "display_name": car["name"], "source_title": car["title"], "source_file": ingest["out"],
        "copyright": car.get("copyright", "\"%s\" by Unity Fan (https://sketchfab.com/unityfan777), public domain (CC0) by the author's statement, modified" % car["title"]),
        "plate_text": car["plate"], "plate_image": "game/assets/vehicles/%s/%s_plate_base.png" % (cid, cid),
        "lods": [0, 1, 2], "materials": mats,
        "add_plate": {"z": car.get("plate_z", [0.40, 0.52])}, "add_floor": {"z": 0.14},
        "add_exhaust": {"x": car.get("exhaust_x", 0.32), "z": car.get("exhaust_z", 0.24)},
        "materials_lod1": dict({m: "M_LightFront" for m in by("M_Lens")}, **{m: "M_Trim" for m in chrome}),
        "nodes_lod1": dict({m: "drop" for m in brakes}, Plate_Added="drop", Exhaust_Added="drop", Floor_Added="trim", **{m: "trim" for m in chrome}),
        "nodes_lod2": dict({m: "drop" for m in brakes + inner + chrome}, Plate_Added="drop", Exhaust_Added="drop", Floor_Added="trim"),
        "wheel_fill_lod2": "M_Tire", "decimate_retry": True, "merge_vertices": True, "decimate": {},
    }
    if not brakes:  # no brake parts in the source: a disc behind the spokes (the engine needs the brake nodes)
        cfg["add_brakes"] = {"mid": True}
        cfg["nodes_lod1"]["Brake_Added"] = "drop"
        cfg["nodes_lod2"]["Brake_Added"] = "drop"
    if "tail_bar" in car:
        cfg["add_tail_bar"] = car["tail_bar"]
    cfg.update(car.get("config", {}))
    cpath = os.path.join(HERE, "vehicle_configs", cid + ".json")
    write(cpath, cfg)
    for attempt in range(2):  # undecimated build, then the ratios from its node sizes
        run = subprocess.run([sys.executable, os.path.join(HERE, "rebuild_vehicles.py"), cid], cwd=ROOT, capture_output=True, text=True, errors="replace")
        print(run.stdout.strip())
        if attempt:
            break
        with open(os.path.join(ROOT, "game/assets/vehicles/%s/%s_prepare_stats.json" % (cid, cid)), encoding="utf-8") as fh:
            stats = json.load(fh)
        for lod in (0, 1, 2):
            dec = {}
            for node, tris in stats["lod%d" % lod]["tris_by_node"].items():
                key = node.split("_")[0] if node.startswith(("wheel_", "brake_")) else node
                want = car.get("budget", {}).get(str(lod), {}).get(key, BUDGET[lod].get(key))  # per-car "budget" override
                if want and tris > want:
                    dec[node] = round(want / tris, 4)
            cfg["decimate"][str(lod)] = dec
        write(cpath, cfg)
    print(cid, json.dumps({"unsubdivided": rep.get("unsubdivided"), "tris": rep["tris"], "size_m": rep["size_m"], "wheels": {w: (v["centre"], v["radius"]) for w, v in rep["wheels"].items()}}))


def main():
    cars = []
    for name in ("unityfan_cars.json", "sketchfab_ccby_cars.json"):
        with open(os.path.join(HERE, name), encoding="utf-8") as fh:
            cars += json.load(fh)
    want = sys.argv[1:]
    for car in cars:
        if not want or car["id"] in want:
            make(car)


if __name__ == "__main__":
    main()
