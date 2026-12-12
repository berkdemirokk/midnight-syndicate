"""Rebuilds the licensed cars from their source GLBs (plain Python, it starts Blender for each car).

Run from the repo root:
  py -3.10 assets_src/pipeline/rebuild_vehicles.py [car_id ...]        no ids = every config in vehicle_configs/

For each config it runs prepare_vehicle.py in Blender (LOD0, LOD1, LOD2 and <car_id>_prepare_stats.json) and then
refreshes the car's three records in ASSET_MANIFEST.json (bytes, sha256, tris, material_count). Afterwards run
  godot --headless --audio-driver Dummy --path game --import
  py -3.10 tools/asset_factory.py validate
  py -3.10 tools/asset_factory.py licenses      (THIRD_PARTY_LICENSES.md carries the sha256 of every car file)
and the tests. A car whose LOD1 or LOD2 reaches beyond its LOD0 box fails the run. Config keys this script reads: source_file (default: assets_src/third_party/vinish_cars/<source_title
in lower case with dashes>.glb) and out_dir (default: game/assets/vehicles/<car_id>).
Two optional keys make a car fully reproducible when its look is more than prepare_vehicle.py's output:
  "build": {"script": "<path from the repo root>", "args": [...]}   Blender script that WRITES source_file (an original body
           built from parameters, e.g. assets_src/vehicles/hero_bodies/); run before prepare, like "deform".
  "post":  [{"script": "<path>", "args": [...]}, ...]                 Blender scripts run in order AFTER prepare on the shipped
           GLBs (light signatures, reshapes, LOD3). Without this list a script that edits the shipped GLBs in place is
           lost on the next rebuild. Each runs as: blender -b --factory-startup -P <script> -- <args...>
Blender: the BLENDER environment variable, else the default install path of Blender 5.3 on Windows.
"""
import glob
import shutil
import tempfile
import hashlib
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from asset_factory import Manifest  # noqa: E402  the lock and the atomic write of every manifest writer
BLENDER = os.environ.get("BLENDER", r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe")
STEP_S = 1800  # one Blender step; a hung step must not hang the rebuild (or a serial job queue) forever


def load_config(car_id):
    with open(os.path.join(HERE, "vehicle_configs", car_id + ".json"), encoding="utf-8") as fh:
        return json.load(fh)


def paths(cfg):
    src = cfg.get("source_file") or "assets_src/third_party/vinish_cars/%s.glb" % cfg["source_title"].lower().replace(" ", "-")
    out = cfg.get("out_dir") or "game/assets/vehicles/%s" % cfg["car_id"]
    return src, out


def build(car_id):
    """Runs the car's steps with its shipped files backed up first: on any failure (a step error, a timeout, an
    exception) the shipped GLBs/stats and the previous source come back, so a failed rebuild never loses a working car."""
    cfg = load_config(car_id)
    src, out = paths(cfg)
    keep = [os.path.join(ROOT, out, f) for f in os.listdir(os.path.join(ROOT, out)) if f.startswith(car_id) and f.endswith((".glb", "_prepare_stats.json"))] if os.path.isdir(os.path.join(ROOT, out)) else []
    if os.path.exists(os.path.join(ROOT, src)):
        keep.append(os.path.join(ROOT, src))
    tmp = tempfile.mkdtemp(prefix="rebuild_%s_" % car_id)
    saved = []
    for i, f in enumerate(keep):
        dst = os.path.join(tmp, "%d_%s" % (i, os.path.basename(f)))
        shutil.copy2(f, dst)
        saved.append((dst, f))
    try:
        ok = _build_steps(car_id)
    except subprocess.TimeoutExpired as e:
        print("%s: a step timed out after %d s: %s" % (car_id, STEP_S, " ".join(str(a) for a in e.cmd[-4:])))
        ok = False
    except Exception as e:  # noqa: BLE001  any failure restores the shipped car
        print("%s: rebuild failed: %r" % (car_id, e))
        ok = False
    if not ok:
        for dst, f in saved:
            shutil.copy2(dst, f)
        print("%s: FAILED, the %d shipped/source files were restored" % (car_id, len(saved)))
    shutil.rmtree(tmp, ignore_errors=True)
    return ok


def _build_steps(car_id):
    cfg = load_config(car_id)
    src, out = paths(cfg)
    ingest = os.path.join(HERE, "ingest_configs", car_id + ".json")
    if cfg.get("build"):  # an original body built from parameters: redone on every run, never a stale file
        if os.path.exists(os.path.join(ROOT, src)):
            os.remove(os.path.join(ROOT, src))
        if not _blender(car_id, "build", cfg["build"]):
            return False
    if cfg.get("deform"):  # a reshaped body (the Gallatin cars): derived from the vinish source, redone on every run
        os.makedirs(os.path.dirname(os.path.join(ROOT, src)), exist_ok=True)
        if os.path.exists(os.path.join(ROOT, src)):
            os.remove(os.path.join(ROOT, src))  # a failed deform must not leave a stale derived source behind
        dres = subprocess.run([BLENDER, "-b", "--factory-startup", "--disable-autoexec", "-P", os.path.join(HERE, cfg["deform"].get("script", "deform_vehicle.py")), "--",
                               cfg["deform"]["preset"], os.path.join(ROOT, cfg["deform"]["from"]), os.path.join(ROOT, src)] + ([str(cfg["deform"]["smooth_m"])] if "smooth_m" in cfg["deform"] else []),
                              cwd=ROOT, timeout=STEP_S, capture_output=True, text=True, errors="replace")
        if dres.returncode != 0 or not os.path.exists(os.path.join(ROOT, src)):
            print("%s: the %s step failed (exit %d)" % (car_id, cfg["deform"].get("script", "deform_vehicle.py"), dres.returncode))
            for ln in (dres.stdout + dres.stderr).splitlines()[-6:]:
                print("   " + ln)
            return False
    if not os.path.exists(os.path.join(ROOT, src)) and os.path.exists(ingest):  # the normalised source is derived: make it
        subprocess.run([BLENDER, "-b", "--factory-startup", "--disable-autoexec", "-P", os.path.join(HERE, "ingest_vehicle.py"), "--", ingest],
                       cwd=ROOT, timeout=STEP_S, capture_output=True, text=True, errors="replace")
    if not os.path.exists(os.path.join(ROOT, src)):
        print("%s: source %s is missing" % (car_id, src))
        return False
    run = subprocess.run([BLENDER, "-b", "--factory-startup", "-P", os.path.join(HERE, "prepare_vehicle.py"), "--", src, car_id, out],
                         cwd=ROOT, timeout=STEP_S, capture_output=True, text=True, errors="replace")
    lines = (run.stdout + run.stderr).splitlines()
    summary = " | ".join(ln for ln in lines if ln.startswith("LOD"))
    problems = [ln for ln in lines if "Traceback" in ln or "Error" in ln or "unmapped" in ln or ln.startswith("WARN LOD")]
    print("%s exit %d %s" % (car_id, run.returncode, summary))
    if run.returncode != 0 and lines:
        problems.append(lines[-1])  # the SystemExit message of prepare_vehicle.py
    for ln in problems[:8]:
        print("   " + ln)
    if run.returncode != 0 or any("Traceback" in ln or "unmapped" in ln for ln in problems):
        return False
    for i, step in enumerate(cfg.get("post", [])):  # after-steps on the shipped GLBs, in the config's order
        if not _blender(car_id, "post %d" % i, step):
            return False
    return True


def _blender(car_id, what, step):
    res = subprocess.run([BLENDER, "-b", "--factory-startup", "-P", os.path.join(ROOT, step["script"]), "--"] + [str(a) for a in step.get("args", [])],
                         cwd=ROOT, timeout=STEP_S, capture_output=True, text=True, errors="replace")
    bad = res.returncode != 0 or "Traceback" in res.stdout + res.stderr
    if bad:
        print("%s: the %s step %s failed (exit %d)" % (car_id, what, step["script"], res.returncode))
        for ln in (res.stdout + res.stderr).splitlines()[-6:]:
            print("   " + ln)
    return not bad


def refresh_manifest(car_ids):
    done = 0
    with Manifest(os.path.join(ROOT, "ASSET_MANIFEST.json")) as man:
        by_id = {r["id"]: r for r in man.data["records"]}
        for car_id in car_ids:
            cfg = load_config(car_id)
            _src, out = paths(cfg)
            with open(os.path.join(ROOT, out, car_id + "_prepare_stats.json"), encoding="utf-8") as fh:
                stats = json.load(fh)
            for lod in cfg.get("lods", [0, 1, 2]):
                rec = by_id.get("%s_lod%d" % (car_id, lod))
                if rec is None:
                    print("   no manifest record %s_lod%d: register it with tools/asset_factory.py" % (car_id, lod))
                    continue
                with open(os.path.join(ROOT, rec["path"]), "rb") as fh:
                    data = fh.read()
                rec.update(bytes=len(data), sha256=hashlib.sha256(data).hexdigest(), tris=stats["lod%d" % lod]["tris"],
                           material_count=stats["lod%d" % lod]["material_count"])
                done += 1
    print("manifest: %d records refreshed" % done)


def main():
    ids = sys.argv[1:] or sorted(os.path.basename(f)[:-5] for f in glob.glob(os.path.join(HERE, "vehicle_configs", "*.json")))
    ok = [car_id for car_id in ids if build(car_id)]
    refresh_manifest(ok)
    return 0 if len(ok) == len(ids) else 1


if __name__ == "__main__":
    sys.exit(main())
