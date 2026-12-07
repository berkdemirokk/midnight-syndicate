#!/usr/bin/env python3
"""One-command GPU verification for the owner's machine (a real GPU; cloud runners have none). Every city: Istanbul
tracks (tod_tracks, car_launch) and the Barcelona city pack (barcelona_tracks, formerly tools/render_barcelona.ps1).

    py -3.10 tools/gpu_verify.py                 # --mode quick (default): about 25-35 min on the RTX 5060 Ti
    py -3.10 tools/gpu_verify.py --mode full     # every track x day/sunset/night x High/Low, 3 launch runs, hitch probe: 2-3 h
    py -3.10 tools/gpu_verify.py --quick         # same as --mode quick
    py -3.10 tools/gpu_verify.py --tracks=yildirim,dolapdere --presets=low
    py -3.10 tools/gpu_verify.py --compare=20261201_120000   # before/after sheets against an earlier run folder
    py -3.10 tools/gpu_verify.py --tracks=bogaz,galata --skip-launch --skip-barcelona   # short look check of two tracks

Two detail profiles (GraphicsPreset.is_phone_profile):
  - budget passes (steps 2-4) start Godot with `-- --phone-profile`: the world and the cars keep the phone LOD
    distances, so the iPhone budgets below are still measured on the phone detail profile on a desktop GPU;
  - the look pass (step 4d) runs without the flag, on Medium and High: the picture a desktop player gets. It has no
    budget gate. Its frames go to look_<preset>/<scenario>/ and are compared with the golden frames
    (docs/quality/GOLDEN_FRAMES.md). It adds one tod_tracks run and one garage run per look preset (not timed yet).
Every row of GPU_VERIFY.md and summary.json names its profile and preset. A profile the capture did not confirm
(sidecar "render" block or the "[CAPTURE] run" log line) is marked, and a budget row measured on the wrong profile fails.

What it runs (all through the capture harness, off-screen, silent, one Godot process at a time):
  1. headless logic gate for the car LOD rule (tests/test_car_lod_single.gd) - a fail stops the run;
  2. tod_tracks: the real race scene, 5 rivals, chase view 10 s after GO, every track x day/sunset/night x High/Low;
     each shot writes a PNG plus a JSON with frame time (avg, p95, p99), draw calls and primitives (PerfProbe);
  3. car_launch: every track x High/Low x RUNS runs, night, 5 rivals: per-frame primitive peak through the start (the
     Low spike after GO that wip/low-car-lod targets), peak draws, and each car's share and the LODs it draws;
  4. garage_premium: the garage hero frame, the four camera presets and the phone layout (High and Low), PerfProbe;
  4d. look pass: tod_tracks and the garage scenario on the desktop profile for each look preset (default Medium and
     High), then devtools/golden_compare.gd against evidence/golden/manifest.json (side-by-sides in golden_<preset>/;
     it counts as a failure only once the manifest's ranges are no longer provisional);
  5. contact sheets (PIL) from those real captures: one per preset (rows = tracks, columns = day/sunset/night), one for the
     garage, the same for the look pass, and with --compare a before/after sheet per frame pair (same scenario, seeds
     and camera time, so the views match);
  6. writes evidence/gpu_verify/<stamp>/summary.json and GPU_VERIFY.md (PASS / FAIL against the budgets below, the
     adapter name from the perf JSON, never an iPhone claim).

Budgets (CLAUDE.md, ROADMAP): Low 230 000 primitives and 230 draw calls in the worst view; High 450 000 and 500
(Medium is held to the High budget). Nothing here is a phone number: an iPhone run is a separate owner step (BLOCKERS B2).
"""
import argparse
import datetime
import glob
import json
import os
import re
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
GAME = os.path.join(REPO, "game")
DEFAULT_GODOT = r"C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe"
TRACKS = ["city", "maslak", "bogaz", "galata", "yildirim", "dolapdere", "taksim", "nisantasi"]
TODS = ["day", "sunset", "night"]
PRESETS = ["low", "high"]
LOOK_PRESETS = ["medium", "high"]  # High last: its frames are the ones left in evidence/screens after the run
BUDGET = {"low": {"primitives": 230000, "draws": 230}, "high": {"primitives": 450000, "draws": 500}}
PHONE_PROFILE_ARG = "--phone-profile"  # read by GraphicsPreset.is_phone_profile(); older scenarios ignore it
PHONE, DESKTOP = "phone", "desktop"
LOOK_GARAGE = "garage"  # the scenario the golden garage frames come from (evidence/golden/manifest.json)
GOLDEN_MANIFEST = os.path.join(REPO, "evidence", "golden", "manifest.json")
GOLDEN_SCRIPT = os.path.join(GAME, "devtools", "golden_compare.gd")
LAUNCH_RE = re.compile(r"CAR_LAUNCH (\S+) (\S+) peak_total=(\d+) peak_visible=(\d+) peak_at=([\d.]+) peak_draws=(\d+)")
PEAK_CARS_RE = re.compile(r"CAR_LAUNCH_PEAK_CARS (.*)")
RUN_RE = re.compile(r"\[CAPTURE\] run preset=(\S+) profile=(\S+) adapter_type=(\S+) lighting_valid=(\S+)")
RENDER_KEYS = ("scaling_3d_scale", "msaa_3d", "screen_space_aa", "anisotropic_filtering", "showroom", "software_renderer", "lighting_valid")


def godot_exe():
    exe = os.environ.get("GODOT") or (DEFAULT_GODOT if os.path.exists(DEFAULT_GODOT) else shutil.which("godot"))
    if not exe:
        raise SystemExit("Godot 4.7.2 not found: set GODOT=<path to the console exe>")
    return exe


def run(cmd, log_path, timeout):
    with open(log_path, "w", encoding="utf-8", errors="replace") as log:
        try:
            p = subprocess.run(cmd, cwd=REPO, stdout=log, stderr=subprocess.STDOUT, timeout=timeout)
            code = p.returncode
        except subprocess.TimeoutExpired:
            code = -999
    return code, open(log_path, encoding="utf-8", errors="replace").read()


def capture(exe, scenario, extra, log_path, timeout=900, profile=PHONE):
    """One capture-harness run. profile PHONE adds --phone-profile (budget passes); DESKTOP leaves it out (look pass)."""
    cmd = [exe, "--path", GAME, "--audio-driver", "Dummy", "--resolution", "1920x1080", "--position", "20000,0",
           "res://devtools/capture_boot.tscn", "--", "--capture=" + scenario, "--timeout=%d" % (timeout - 30)] + extra
    if profile == PHONE:
        cmd.append(PHONE_PROFILE_ARG)
    return run(cmd, log_path, timeout)


def shot_name(track, tod, preset):
    """tod_tracks names its shots <track>_<tod>, plus _<preset> when the preset is not high."""
    return "%s_%s%s" % (track, tod, "" if preset == "high" else "_" + preset)


def budget_for(preset):
    return BUDGET["low" if str(preset) == "low" else "high"]


def read_json(path):
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def render_facts(requested, meta=None, log_text=""):
    """Profile and render settings of one capture for a summary row. The profile is the one the capture recorded (sidecar
    "render" block, else the "[CAPTURE] run" log line); when neither exists (an older harness) it is the requested one,
    marked profile_confirmed False. profile_mismatch: the capture ran on another profile than this pass asked for."""
    render = (meta or {}).get("render") or {}
    facts = {"profile": requested, "profile_confirmed": False}
    recorded = None
    if "phone_profile" in render:
        recorded = PHONE if render["phone_profile"] else DESKTOP
    else:
        m = RUN_RE.search(log_text or "")
        if m:
            recorded = m.group(2)
            if m.group(4) == "false":
                facts["lighting_valid"] = False
    if recorded is not None:
        facts["profile"] = recorded
        facts["profile_confirmed"] = True
        if recorded != requested:
            facts["profile_mismatch"] = True
    for k in RENDER_KEYS:
        if k in render:
            facts[k] = render[k]
    return facts


def profile_cell(row):
    """Profile column text: the profile, marked when the capture did not confirm it or ran on the wrong one."""
    text = str(row.get("profile", "?"))
    if row.get("profile_mismatch"):
        return text + " (WRONG)"
    return text if row.get("profile_confirmed") else text + " (not confirmed)"


def contact_sheets(out, tracks, tods, presets, compare, look_presets=()):
    """Contact sheets from the captures of this run (and side-by-side pairs with an earlier run). PIL only; skipped with a note
    when PIL is missing. Every tile is a real capture file; a missing capture is a grey tile labelled MISSING."""
    try:
        from PIL import Image, ImageDraw
    except ImportError:
        print("PIL not installed: contact sheets skipped (py -3.10 -m pip install pillow, owner approval)")
        return []
    made = []
    tw, th = 480, 270

    def tile(path, label):
        im = Image.open(path).convert("RGB").resize((tw, th)) if path and os.path.exists(path) else Image.new("RGB", (tw, th), (60, 60, 60))
        d = ImageDraw.Draw(im)
        # label along the bottom edge: across the top it hid the garage header and read as a clipped title
        d.rectangle([0, th - 18, tw, th], fill=(0, 0, 0))
        d.text((4, th - 15), label if path and os.path.exists(path) else label + " MISSING", fill=(255, 255, 255))
        return im

    def sheets(preset, track_dir, garage_dir, prefix, label):
        """sheet_<prefix>tracks_<preset>.jpg and sheet_<prefix>garage_<preset>.jpg; label goes on every tile."""
        if tracks and tods:
            sheet = Image.new("RGB", (tw * len(tods), th * len(tracks)), (20, 20, 20))
            for ri, t in enumerate(tracks):
                for ci, tod in enumerate(tods):
                    name = shot_name(t, tod, preset)
                    sheet.paste(tile(os.path.join(track_dir, name + ".png"), label + name), (ci * tw, ri * th))
            p = os.path.join(out, "sheet_%stracks_%s.jpg" % (prefix, preset))
            sheet.save(p, quality=88)
            made.append(os.path.basename(p))
        gfiles = sorted(glob.glob(os.path.join(garage_dir, "*.png")))[:8]
        if gfiles:
            gs = Image.new("RGB", (tw * 4, th * ((len(gfiles) + 3) // 4)), (20, 20, 20))
            for k, f in enumerate(gfiles):
                gs.paste(tile(f, label + os.path.basename(f)), ((k % 4) * tw, (k // 4) * th))
            p = os.path.join(out, "sheet_%sgarage_%s.jpg" % (prefix, preset))
            gs.save(p, quality=88)
            made.append(os.path.basename(p))

    for preset in presets:
        sheets(preset, out, os.path.join(out, "garage_" + preset), "", "")
    for preset in look_presets:  # desktop detail profile: the frames a desktop player sees
        ldir = os.path.join(out, "look_" + preset)
        if os.path.isdir(ldir):
            sheets(preset, os.path.join(ldir, "tod_tracks"), os.path.join(ldir, LOOK_GARAGE), "look_", "LOOK desktop ")
    if compare:
        old = os.path.join(REPO, "evidence", "gpu_verify", compare)
        pairs = [f for f in sorted(glob.glob(os.path.join(out, "*.png"))) if os.path.exists(os.path.join(old, os.path.basename(f)))]
        for f in pairs:
            name = os.path.basename(f)[:-4]
            ba = Image.new("RGB", (tw * 2, th), (20, 20, 20))
            ba.paste(tile(os.path.join(old, name + ".png"), "BEFORE " + compare + " " + name), (0, 0))
            ba.paste(tile(f, "AFTER " + os.path.basename(out) + " " + name), (tw, 0))
            p = os.path.join(out, "before_after_%s.jpg" % name)
            ba.save(p, quality=88)
            made.append(os.path.basename(p))
    return made


def look_pass(exe, out, a, tracks, tods, look_presets, summary):
    """Step 4d: the frames a desktop player gets (desktop detail profile, no --phone-profile), per look preset, with no
    budget gate. Copies them to <out>/look_<preset>/<scenario>/ under the harness's own file names, then runs the golden
    comparison on that folder. Rows go to summary["look"], the comparison results to summary["golden"]."""
    screens = os.path.join(REPO, "evidence", "screens")
    print("[4d/5] look pass on the desktop detail profile: %s" % ", ".join(look_presets))
    for preset in look_presets:
        ldir = os.path.join(out, "look_" + preset)
        jobs = []  # (scenario, user args, timeout, expected shot names or None when the scenario decides)
        if not a.skip_tod:
            jobs.append(("tod_tracks", ["--preset=" + preset, "--tracks=" + ",".join(tracks), "--tods=" + ",".join(tods)],
                         300 * len(tracks) * len(tods), [shot_name(t, tod, preset) for t in tracks for tod in tods]))
        if not a.skip_garage:
            jobs.append((LOOK_GARAGE, ["--preset=" + preset], 900, None))
        for scenario, extra, timeout, expected in jobs:
            sdir = os.path.join(ldir, scenario)
            os.makedirs(sdir, exist_ok=True)
            # The budget passes wrote files of the same names: only files newer than this marker belong to this capture.
            marker = os.path.join(out, "look_%s_%s.start" % (scenario, preset))
            open(marker, "w").close()
            started = os.path.getmtime(marker)  # the file system's own clock, so it compares with the sidecars' mtime
            os.remove(marker)
            code, text = capture(exe, scenario, extra, os.path.join(out, "look_%s_%s.log" % (scenario, preset)), timeout=timeout, profile=DESKTOP)
            fresh = set(js for js in glob.glob(os.path.join(screens, scenario, "*.json")) if os.path.getmtime(js) >= started)
            names = expected if expected is not None else sorted(os.path.basename(js)[:-5] for js in fresh)
            for name in names or ["(no frame)"]:
                js = os.path.join(screens, scenario, name + ".json")
                row = {"scenario": scenario, "name": name, "preset": preset, "exit": code}
                meta = read_json(js) if js in fresh else None
                row.update(render_facts(DESKTOP, meta, text))
                if meta is None:
                    row["missing"] = True
                else:
                    perf = meta.get("perf", {})
                    summary["adapter"] = summary["adapter"] or perf.get("adapter")
                    row.update({k: perf.get(k) for k in ("primitives", "draw_calls", "frame_ms_avg", "frame_ms_p99")})
                    for ext in (".png", ".json"):
                        if os.path.exists(js[:-5] + ext):
                            shutil.copy2(js[:-5] + ext, sdir)
                    if os.path.exists(os.path.join(sdir, name + ".png")):
                        row["file"] = "look_%s/%s/%s.png" % (preset, scenario, name)
                summary["look"].append(row)
        if a.skip_golden or not jobs or not os.path.exists(GOLDEN_MANIFEST) or not os.path.exists(GOLDEN_SCRIPT):
            continue
        gname = "golden_" + preset
        code, _ = run([exe, "--headless", "--path", GAME, "-s", "res://devtools/golden_compare.gd", "--", "--manifest=" + GOLDEN_MANIFEST,
                       "--candidate=" + ldir, "--out=" + os.path.join(out, gname)], os.path.join(out, gname + ".log"), 900)
        report = read_json(os.path.join(out, gname, "golden_report.json"))
        summary["golden"].append({"preset": preset, "profile": DESKTOP, "exit": code, "dir": gname,
                                  "ranges_status": report.get("ranges_status"), "counts": report.get("summary")})


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--quick", action="store_true", help="alias of --mode quick")
    ap.add_argument("--mode", choices=["quick", "full"], default="quick")
    ap.add_argument("--skip-barcelona", action="store_true")
    ap.add_argument("--tracks", default=",".join(TRACKS))
    ap.add_argument("--presets", default=",".join(PRESETS))
    ap.add_argument("--runs", type=int, default=0, help="car_launch runs per cell (default: quick 1, full 3)")
    ap.add_argument("--skip-tod", action="store_true")
    ap.add_argument("--skip-launch", action="store_true")
    ap.add_argument("--skip-garage", action="store_true")
    ap.add_argument("--compare", default="", help="stamp of an earlier evidence/gpu_verify run for before/after sheets")
    ap.add_argument("--look-presets", default=",".join(LOOK_PRESETS), help="presets of the look pass (desktop detail profile, no budget gate)")
    ap.add_argument("--skip-look", action="store_true", help="no look pass (budget passes only, as before the look pass existed)")
    ap.add_argument("--skip-golden", action="store_true", help="look pass without the golden frame comparison")
    a = ap.parse_args()
    tracks = [t for t in a.tracks.split(",") if t]
    presets = [p for p in a.presets.split(",") if p]
    look_presets = [] if a.skip_look else [p for p in a.look_presets.split(",") if p]
    full = a.mode == "full" and not a.quick
    tods = TODS if full else ["day", "night"]
    runs = a.runs or (3 if full else 1)
    exe = godot_exe()
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    out = os.path.join(REPO, "evidence", "gpu_verify", stamp)
    os.makedirs(out, exist_ok=True)
    try:
        sha = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=REPO, text=True).strip()
        dirty = bool(subprocess.check_output(["git", "status", "--porcelain", "--untracked-files=no", "game"], cwd=REPO, text=True).strip())
    except (OSError, subprocess.CalledProcessError):
        sha, dirty = "unknown", False
    summary = {"stamp": stamp, "mode": "full" if full else "quick", "commit": sha, "game_tree_dirty": dirty, "godot": exe, "tracks": tracks, "presets": presets, "tods": tods, "runs": runs,
               "budget": BUDGET, "adapter": None, "lod_gate": None, "tod": [], "launch": [],
               "profiles": {"budget": PHONE, "look": DESKTOP, "phone_arg": PHONE_PROFILE_ARG}, "look_presets": look_presets, "look": [], "golden": []}

    print("[1/5] import and car LOD logic gate")
    run([exe, "--headless", "--path", GAME, "--import"], os.path.join(out, "import.log"), 3600)
    code, text = run([exe, "--headless", "--audio-driver", "Dummy", "--fixed-fps", "60", "--path", GAME, "-s",
                      "res://tests/run_tests.gd", "--", "--only=test_car_lod_single"], os.path.join(out, "lod_gate.log"), 1800)
    summary["lod_gate"] = "PASS" if code == 0 and "0 failed" in text else "FAIL"
    if summary["lod_gate"] != "PASS":
        json.dump(summary, open(os.path.join(out, "summary.json"), "w"), indent=2)
        raise SystemExit("car LOD logic gate failed, see %s" % os.path.join(out, "lod_gate.log"))

    if not a.skip_tod:
        print("[2/5] tod_tracks: %d tracks x %d times of day x %d presets" % (len(tracks), len(tods), len(presets)))
        for preset in presets:
            log = os.path.join(out, "tod_tracks_%s.log" % preset)
            code, text = capture(exe, "tod_tracks", ["--preset=" + preset, "--tracks=" + ",".join(tracks), "--tods=" + ",".join(tods)],
                                 log, timeout=300 * len(tracks) * len(tods))
            for t in tracks:
                for tod in tods:
                    name = shot_name(t, tod, preset)
                    js = os.path.join(REPO, "evidence", "screens", "tod_tracks", name + ".json")
                    row = {"track": t, "tod": tod, "preset": preset, "exit": code}
                    meta = None
                    if os.path.exists(js) and os.path.getmtime(js) > os.path.getmtime(os.path.join(out, "import.log")):
                        meta = read_json(js)
                    row.update(render_facts(PHONE, meta, text))
                    if meta is not None:
                        perf = meta.get("perf", {})
                        summary["adapter"] = summary["adapter"] or perf.get("adapter")
                        row.update({k: perf.get(k) for k in ("primitives", "draw_calls", "frame_ms_avg", "frame_ms_p95", "frame_ms_p99", "video_mem_mb")})
                        for ext in (".png", ".json"):
                            src = os.path.join(REPO, "evidence", "screens", "tod_tracks", name + ext)
                            if os.path.exists(src):
                                shutil.copy2(src, os.path.join(out, name + ext))
                    else:
                        row["missing"] = True
                    summary["tod"].append(row)

    if not a.skip_launch:
        print("[3/5] car_launch: %d tracks x %d presets x %d runs" % (len(tracks), len(presets), runs))
        for preset in presets:
            for t in tracks:
                for k in range(runs):
                    log = os.path.join(out, "car_launch_%s_%s_%d.log" % (t, preset, k + 1))
                    code, text = capture(exe, "car_launch", ["--preset=" + preset, "--track=" + t, "--at=10"], log, timeout=600)
                    m = LAUNCH_RE.search(text)
                    row = {"track": t, "preset": preset, "run": k + 1, "exit": code}
                    row.update(render_facts(PHONE, None, text))  # car_launch takes no shot: the log line is the record
                    if m:
                        row.update({"peak_total": int(m.group(3)), "peak_visible": int(m.group(4)), "peak_at_s": float(m.group(5)), "peak_draws": int(m.group(6))})
                        pc = PEAK_CARS_RE.search(text)
                        row["peak_cars"] = pc.group(1) if pc else ""
                    else:
                        row["missing"] = True
                    summary["launch"].append(row)

    if not a.skip_garage:
        print("[4/5] garage hero frames")
        for preset in presets:
            log = os.path.join(out, "garage_%s.log" % preset)
            code, text = capture(exe, "garage_premium", ["--preset=" + preset], log, timeout=900)
            gdir = os.path.join(out, "garage_" + preset)
            os.makedirs(gdir, exist_ok=True)
            for f in glob.glob(os.path.join(REPO, "evidence", "screens", "garage_premium", "*")):
                if os.path.getmtime(f) > os.path.getmtime(os.path.join(out, "import.log")):
                    shutil.copy2(f, gdir)
            grow = {"preset": preset, "exit": code, "files": len(os.listdir(gdir))}
            grow.update(render_facts(PHONE, read_json(os.path.join(gdir, "desktop_overview.json")), text))
            summary.setdefault("garage", []).append(grow)
    if not a.skip_barcelona:
        print("[4b/5] Barcelona city pack (barcelona_tracks)")
        bdir = os.path.join(REPO, "evidence", "screens", "barcelona_tracks")
        for preset in presets:
            for tod in (TODS if full else ["night"]):
                log = os.path.join(out, "barcelona_%s_%s.log" % (preset, tod))
                code, text = capture(exe, "barcelona_tracks", ["--preset=" + preset, "--tod=" + tod], log, timeout=1800)
                brun = {"preset": preset, "tod": tod, "exit": code}
                brun.update(render_facts(PHONE, None, text))
                summary.setdefault("barcelona_runs", []).append(brun)
        for js in sorted(glob.glob(os.path.join(bdir, "*.json"))):
            if os.path.getmtime(js) <= os.path.getmtime(os.path.join(out, "import.log")):
                continue
            meta = json.load(open(js, encoding="utf-8"))
            perf = meta.get("perf", {})
            summary["adapter"] = summary["adapter"] or perf.get("adapter")
            brow = {"name": meta.get("name", os.path.basename(js)[:-5]), "preset": meta.get("preset", ""),
                    "primitives": perf.get("primitives"), "draw_calls": perf.get("draw_calls"),
                    "frame_ms_avg": perf.get("frame_ms_avg"), "frame_ms_p99": perf.get("frame_ms_p99")}
            brow.update(render_facts(PHONE, meta))
            summary.setdefault("barcelona", []).append(brow)
            for ext in (".png", ".json"):
                src = js[:-5] + ext
                if os.path.exists(src):
                    shutil.copy2(src, os.path.join(out, os.path.basename(src)))
    if full:
        print("[4c/5] start hitch probe (shader warm-up after GO, Bogaz)")
        hj = os.path.join(out, "hitch_probe.json")
        code, _ = run([exe, "--audio-driver", "Dummy", "--resolution", "1920x1080", "--position", "20000,0", "--path", GAME, "-s",
                       "res://devtools/scenarios/hitch_probe.gd", "--", "--out=" + hj, "--length=30", PHONE_PROFILE_ARG], os.path.join(out, "hitch_probe.log"), 900)
        summary["hitch_probe"] = {"exit": code, "file": os.path.basename(hj) if os.path.exists(hj) else None, "profile": PHONE}
    if look_presets:
        look_pass(exe, out, a, tracks, tods, look_presets, summary)
    sheets = contact_sheets(out, tracks, tods, presets, a.compare, look_presets)
    summary["sheets"] = sheets

    print("[5/5] summary")
    lines = ["# GPU verification %s (%s mode)" % (stamp, summary["mode"]), "",
             "Commit: `%s`%s." % (summary["commit"], " (game/ has uncommitted changes)" if summary["game_tree_dirty"] else ""),
             "Machine: %s (desktop GPU; NOT an iPhone number). Godot: `%s`." % (summary["adapter"] or "adapter unknown", exe),
             "Car LOD logic gate: %s." % summary["lod_gate"], "",
             "Budgets: Low %d primitives / %d draws, High %d / %d." % (BUDGET["low"]["primitives"], BUDGET["low"]["draws"], BUDGET["high"]["primitives"], BUDGET["high"]["draws"]),
             "Profiles: the budget tables are measured on the phone detail profile (`-- %s`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; \"not confirmed\" means the capture left no record of it." % PHONE_PROFILE_ARG, ""]
    fails = 0
    if any(r.get("lighting_valid") is False for r in summary["tod"] + summary["launch"] + summary["look"] + summary.get("garage", []) + summary.get("barcelona", [])):
        summary["lighting_valid"] = False
        lines += ["WARNING: at least one capture ran on llvmpipe (the CPU renderer) without GALLIVM_PERF=nopt. Its frames are unlit: not look evidence, and never performance evidence.", ""]

    def verdict(r, ok):
        """A budget measured on the wrong detail profile is not a pass, whatever its numbers say."""
        return "WRONG PROFILE" if r.get("profile_mismatch") else ("PASS" if ok else "FAIL")

    if summary["tod"]:
        lines += ["## Chase view 10 s after GO (tod_tracks)", "", "| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |", "|---|---|---|---|---|---|---|---|---|"]
        for r in summary["tod"]:
            if r.get("missing"):
                lines.append("| %s | %s | %s | %s | - | - | - | - | MISSING |" % (r["track"], r["tod"], r["preset"], profile_cell(r)))
                fails += 1
                continue
            b = budget_for(r["preset"])
            ok = (r["primitives"] or 0) <= b["primitives"] and (r["draw_calls"] or 0) <= b["draws"]
            fails += 0 if ok and not r.get("profile_mismatch") else 1
            lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % (r["track"], r["tod"], r["preset"], profile_cell(r), r["primitives"], r["draw_calls"], r["frame_ms_avg"], r["frame_ms_p99"], verdict(r, ok)))
        lines.append("")
    if summary["launch"]:
        lines += ["## Race start peak, all passes (car_launch, night, 5 rivals)", "", "| track | preset | profile | run | peak primitives | at s | peak draws | verdict |", "|---|---|---|---|---|---|---|---|"]
        for r in summary["launch"]:
            if r.get("missing"):
                lines.append("| %s | %s | %s | %d | - | - | - | MISSING |" % (r["track"], r["preset"], profile_cell(r), r["run"]))
                fails += 1
                continue
            b = budget_for(r["preset"])
            ok = r["peak_total"] <= b["primitives"] and r["peak_draws"] <= b["draws"]
            fails += 0 if ok and not r.get("profile_mismatch") else 1
            lines.append("| %s | %s | %s | %d | %d | %.2f | %d | %s |" % (r["track"], r["preset"], profile_cell(r), r["run"], r["peak_total"], r["peak_at_s"], r["peak_draws"], verdict(r, ok)))
        lines.append("")
    if summary.get("barcelona"):
        lines += ["## Barcelona city pack (barcelona_tracks)", "", "| frame | preset | profile | primitives | draws | ms avg | ms p99 | verdict |", "|---|---|---|---|---|---|---|---|"]
        for r in summary["barcelona"]:
            b = budget_for(r["preset"])
            ok = (r["primitives"] or 0) <= b["primitives"] and (r["draw_calls"] or 0) <= b["draws"]
            fails += 0 if ok and not r.get("profile_mismatch") else 1
            lines.append("| %s | %s | %s | %s | %s | %s | %s | %s |" % (r["name"], r["preset"], profile_cell(r), r["primitives"], r["draw_calls"], r["frame_ms_avg"], r["frame_ms_p99"], verdict(r, ok)))
        lines.append("")
    look_fails = 0
    if summary["look"]:
        lines += ["## Look pass: what a desktop player sees (desktop detail profile, no budget gate)", "",
                  "Numbers are for information; nothing here is held to the iPhone budgets. Look at the frames in `look_<preset>/` and at the golden side-by-sides.", "",
                  "| scenario | frame | preset | profile | 3D scale | MSAA | post AA | aniso | primitives | draws | ms avg | note |", "|---|---|---|---|---|---|---|---|---|---|---|---|"]
        for r in summary["look"]:
            note = ""
            if r.get("missing"):
                note = "MISSING"
            elif r.get("profile_mismatch"):
                note = "WRONG PROFILE"
            elif r.get("lighting_valid") is False:
                note = "UNLIT, not evidence"
            look_fails += 1 if note else 0
            cells = [r.get(k, "-") if not r.get("missing") else "-" for k in ("scaling_3d_scale", "msaa_3d", "screen_space_aa", "anisotropic_filtering", "primitives", "draw_calls", "frame_ms_avg")]
            lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % tuple([r["scenario"], r["name"], r["preset"], profile_cell(r)] + cells + [note]))
        lines.append("")
    fails += look_fails
    golden_fails = 0
    if summary["golden"]:
        lines += ["## Golden frame comparison (tripwires; the picture decides)", "",
                  "Side-by-sides (golden left, this run right) and `golden_report.json` are in each folder. Rules: docs/quality/GOLDEN_FRAMES.md.", "",
                  "| preset | profile | ok | range broken | candidate missing | unlit | golden unavailable | folder | ranges |", "|---|---|---|---|---|---|---|---|---|"]
        # The manifest, not the report, says whether the ranges are final: a comparison that crashed leaves no report.
        manifest_status = str(read_json(GOLDEN_MANIFEST).get("ranges_status") or "provisional")
        for g in summary["golden"]:
            provisional = str(g.get("ranges_status") or manifest_status).startswith("provisional")
            # "candidate missing" alone never fails here: quick mode has no sunset and --tracks may leave a golden's track
            # out. A capture this run asked for and did not get already fails in the look table.
            c = g.get("counts")
            bad = c is None or any(int(c.get(k) or 0) > 0 for k in ("range_broken", "candidate_unlit", "golden_unavailable"))
            golden_fails += 1 if bad and not provisional else 0
            c = c or {}
            lines.append("| %s | %s | %s | %s | %s | %s | %s | `%s/` | %s |" % (g["preset"], g["profile"], c.get("ok", "-"), c.get("range_broken", "-"), c.get("candidate_missing", "-"),
                                                                             c.get("candidate_unlit", "-"), c.get("golden_unavailable", "-"), g["dir"], g.get("ranges_status") or "no report (see %s.log)" % g["dir"]))
        lines += ["", "While the manifest's ranges are provisional this table does not count as a failure; once re-baselined, a broken range, an unlit candidate, an unverifiable golden or a missing report does. "
                  "\"candidate missing\" is a golden frame this run did not capture (quick mode has no sunset): look at the look table for captures that were asked for and are missing."]
        lines.append("")
    fails += golden_fails
    # Prioritised defects: every over-budget or missing cell, worst overrun first (ratio to the budget of its preset).
    defects = []
    for r in summary["look"]:
        if r.get("missing"):
            defects.append((99.0, "look %s %s %s: capture missing (see its log)" % (r["scenario"], r["name"], r["preset"])))
        elif r.get("lighting_valid") is False:
            defects.append((97.0, "look %s %s %s: unlit frame (llvmpipe without GALLIVM_PERF=nopt), not evidence" % (r["scenario"], r["name"], r["preset"])))
    for r in summary["tod"] + summary["launch"] + summary.get("barcelona", []):
        pre = "low" if str(r.get("preset")) == "low" else "high"
        b = BUDGET[pre]
        name = r.get("name") or "%s %s%s" % (r.get("track"), r.get("tod", "launch"), (" run %d" % r["run"]) if "run" in r else "")
        if r.get("missing"):
            defects.append((99.0, "%s %s: capture missing (see its log)" % (name, pre)))
            continue
        if r.get("profile_mismatch"):
            defects.append((98.0, "%s %s: measured on the %s detail profile, not the phone profile the budget is for" % (name, pre, r.get("profile"))))
            continue
        prims = r.get("primitives", r.get("peak_total")) or 0
        draws = r.get("draw_calls", r.get("peak_draws")) or 0
        ratio = max(prims / b["primitives"], draws / b["draws"])
        if ratio > 1.0:
            defects.append((ratio, "%s %s: %d primitives / %d draws (%.0f %% of budget)" % (name, pre, prims, draws, ratio * 100)))
    defects.sort(reverse=True)
    summary["defects"] = [d[1] for d in defects]
    lines += ["## Prioritised defects (worst first)", ""] + (["%d. %s" % (i + 1, d[1]) for i, d in enumerate(defects)] or ["None over budget."]) + [""]
    lines += ["Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).", ""]
    if summary.get("sheets"):
        lines += ["## Contact sheets (real captures of this run)", ""] + ["- `%s`" % x for x in summary["sheets"]] + [""]
    lines.append("Cells over budget, missing or on the wrong profile: %d (of which look pass %d, golden comparison %d). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine." % (fails, look_fails, golden_fails))
    summary["fails"] = fails
    summary["look_fails"] = look_fails
    summary["golden_fails"] = golden_fails
    json.dump(summary, open(os.path.join(out, "summary.json"), "w", encoding="utf-8"), indent=2)
    open(os.path.join(out, "GPU_VERIFY.md"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
    print("wrote %s (%d cells over budget, missing or on the wrong profile)" % (os.path.join(out, "GPU_VERIFY.md"), fails))
    return 0 if fails == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
