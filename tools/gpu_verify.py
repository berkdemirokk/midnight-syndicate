#!/usr/bin/env python3
"""One-command GPU verification for the owner's machine (a real GPU; cloud runners have none). Every city: Istanbul
tracks (tod_tracks, car_launch) and the Barcelona city pack (barcelona_tracks, formerly tools/render_barcelona.ps1).

    py -3.10 tools/gpu_verify.py                 # --mode quick (default): about 25-35 min on the RTX 5060 Ti
    py -3.10 tools/gpu_verify.py --mode full     # every track x day/sunset/night x High/Low, 3 launch runs, hitch probe: 2-3 h
    py -3.10 tools/gpu_verify.py --quick         # same as --mode quick
    py -3.10 tools/gpu_verify.py --tracks=yildirim,dolapdere --presets=low
    py -3.10 tools/gpu_verify.py --compare=20261201_120000   # before/after sheets against an earlier run folder

What it runs (all through the capture harness, off-screen, silent, one Godot process at a time):
  1. headless logic gate for the car LOD rule (tests/test_car_lod_single.gd) - a fail stops the run;
  2. tod_tracks: the real race scene, 5 rivals, chase view 10 s after GO, every track x day/sunset/night x High/Low;
     each shot writes a PNG plus a JSON with frame time (avg, p95, p99), draw calls and primitives (PerfProbe);
  3. car_launch: every track x High/Low x RUNS runs, night, 5 rivals: per-frame primitive peak through the start (the
     Low spike after GO that wip/low-car-lod targets), peak draws, and each car's share and the LODs it draws;
  4. garage_premium: the garage hero frame, the four camera presets and the phone layout (High and Low), PerfProbe;
  5. contact sheets (PIL) from those real captures: one per preset (rows = tracks, columns = day/sunset/night), one for the
     garage, and with --compare a before/after sheet per frame pair (same scenario, seeds and camera time, so the views match);
  6. writes evidence/gpu_verify/<stamp>/summary.json and GPU_VERIFY.md (PASS / FAIL against the budgets below, the
     adapter name from the perf JSON, never an iPhone claim).

Budgets (CLAUDE.md, ROADMAP): Low 230 000 primitives and 230 draw calls in the worst view; High 450 000 and 500.
Nothing here is a phone number: an iPhone run is a separate owner step (BLOCKERS B2).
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
BUDGET = {"low": {"primitives": 230000, "draws": 230}, "high": {"primitives": 450000, "draws": 500}}
LAUNCH_RE = re.compile(r"CAR_LAUNCH (\S+) (\S+) peak_total=(\d+) peak_visible=(\d+) peak_at=([\d.]+) peak_draws=(\d+)")
PEAK_CARS_RE = re.compile(r"CAR_LAUNCH_PEAK_CARS (.*)")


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


def capture(exe, scenario, extra, log_path, timeout=900):
    cmd = [exe, "--path", GAME, "--audio-driver", "Dummy", "--resolution", "1920x1080", "--position", "20000,0",
           "res://devtools/capture_boot.tscn", "--", "--capture=" + scenario, "--timeout=%d" % (timeout - 30)] + extra
    return run(cmd, log_path, timeout)


def contact_sheets(out, tracks, tods, presets, compare):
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
        d.rectangle([0, 0, tw, 18], fill=(0, 0, 0))
        d.text((4, 3), label if path and os.path.exists(path) else label + " MISSING", fill=(255, 255, 255))
        return im

    for preset in presets:
        sheet = Image.new("RGB", (tw * len(tods), th * len(tracks)), (20, 20, 20))
        for ri, t in enumerate(tracks):
            for ci, tod in enumerate(tods):
                name = "%s_%s%s" % (t, tod, "" if preset == "high" else "_" + preset)
                sheet.paste(tile(os.path.join(out, name + ".png"), name), (ci * tw, ri * th))
        p = os.path.join(out, "sheet_tracks_%s.jpg" % preset)
        sheet.save(p, quality=88)
        made.append(os.path.basename(p))
        gfiles = sorted(glob.glob(os.path.join(out, "garage_" + preset, "*.png")))[:8]
        if gfiles:
            gs = Image.new("RGB", (tw * 4, th * ((len(gfiles) + 3) // 4)), (20, 20, 20))
            for k, f in enumerate(gfiles):
                gs.paste(tile(f, os.path.basename(f)), ((k % 4) * tw, (k // 4) * th))
            p = os.path.join(out, "sheet_garage_%s.jpg" % preset)
            gs.save(p, quality=88)
            made.append(os.path.basename(p))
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
    a = ap.parse_args()
    tracks = [t for t in a.tracks.split(",") if t]
    presets = [p for p in a.presets.split(",") if p]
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
               "budget": BUDGET, "adapter": None, "lod_gate": None, "tod": [], "launch": []}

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
            code, _ = capture(exe, "tod_tracks", ["--preset=" + preset, "--tracks=" + ",".join(tracks), "--tods=" + ",".join(tods)],
                              log, timeout=300 * len(tracks) * len(tods))
            for t in tracks:
                for tod in tods:
                    name = "%s_%s%s" % (t, tod, "" if preset == "high" else "_" + preset)
                    js = os.path.join(REPO, "evidence", "screens", "tod_tracks", name + ".json")
                    row = {"track": t, "tod": tod, "preset": preset, "exit": code}
                    if os.path.exists(js) and os.path.getmtime(js) > os.path.getmtime(os.path.join(out, "import.log")):
                        perf = json.load(open(js, encoding="utf-8")).get("perf", {})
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
            code, _ = capture(exe, "garage_premium", ["--preset=" + preset], log, timeout=900)
            gdir = os.path.join(out, "garage_" + preset)
            os.makedirs(gdir, exist_ok=True)
            for f in glob.glob(os.path.join(REPO, "evidence", "screens", "garage_premium", "*")):
                if os.path.getmtime(f) > os.path.getmtime(os.path.join(out, "import.log")):
                    shutil.copy2(f, gdir)
            summary.setdefault("garage", []).append({"preset": preset, "exit": code, "files": len(os.listdir(gdir))})
    if not a.skip_barcelona:
        print("[4b/5] Barcelona city pack (barcelona_tracks)")
        bdir = os.path.join(REPO, "evidence", "screens", "barcelona_tracks")
        for preset in presets:
            for tod in (TODS if full else ["night"]):
                log = os.path.join(out, "barcelona_%s_%s.log" % (preset, tod))
                code, _ = capture(exe, "barcelona_tracks", ["--preset=" + preset, "--tod=" + tod], log, timeout=1800)
                summary.setdefault("barcelona_runs", []).append({"preset": preset, "tod": tod, "exit": code})
        for js in sorted(glob.glob(os.path.join(bdir, "*.json"))):
            if os.path.getmtime(js) <= os.path.getmtime(os.path.join(out, "import.log")):
                continue
            meta = json.load(open(js, encoding="utf-8"))
            perf = meta.get("perf", {})
            summary["adapter"] = summary["adapter"] or perf.get("adapter")
            summary.setdefault("barcelona", []).append({"name": meta.get("name", os.path.basename(js)[:-5]), "preset": meta.get("preset", ""),
                                                        "primitives": perf.get("primitives"), "draw_calls": perf.get("draw_calls"),
                                                        "frame_ms_avg": perf.get("frame_ms_avg"), "frame_ms_p99": perf.get("frame_ms_p99")})
            for ext in (".png", ".json"):
                src = js[:-5] + ext
                if os.path.exists(src):
                    shutil.copy2(src, os.path.join(out, os.path.basename(src)))
    if full:
        print("[4c/5] start hitch probe (shader warm-up after GO, Bogaz)")
        hj = os.path.join(out, "hitch_probe.json")
        code, _ = run([exe, "--audio-driver", "Dummy", "--resolution", "1920x1080", "--position", "20000,0", "--path", GAME, "-s",
                       "res://devtools/scenarios/hitch_probe.gd", "--", "--out=" + hj, "--length=30"], os.path.join(out, "hitch_probe.log"), 900)
        summary["hitch_probe"] = {"exit": code, "file": os.path.basename(hj) if os.path.exists(hj) else None}
    sheets = contact_sheets(out, tracks, tods, presets, a.compare)
    summary["sheets"] = sheets

    print("[5/5] summary")
    lines = ["# GPU verification %s (%s mode)" % (stamp, summary["mode"]), "",
             "Commit: `%s`%s." % (summary["commit"], " (game/ has uncommitted changes)" if summary["game_tree_dirty"] else ""),
             "Machine: %s (desktop GPU; NOT an iPhone number). Godot: `%s`." % (summary["adapter"] or "adapter unknown", exe),
             "Car LOD logic gate: %s." % summary["lod_gate"], "",
             "Budgets: Low %d primitives / %d draws, High %d / %d." % (BUDGET["low"]["primitives"], BUDGET["low"]["draws"], BUDGET["high"]["primitives"], BUDGET["high"]["draws"]), ""]
    fails = 0
    if summary["tod"]:
        lines += ["## Chase view 10 s after GO (tod_tracks)", "", "| track | tod | preset | primitives | draws | ms avg | ms p99 | verdict |", "|---|---|---|---|---|---|---|---|"]
        for r in summary["tod"]:
            if r.get("missing"):
                lines.append("| %s | %s | %s | - | - | - | - | MISSING |" % (r["track"], r["tod"], r["preset"]))
                fails += 1
                continue
            b = BUDGET[r["preset"]]
            ok = (r["primitives"] or 0) <= b["primitives"] and (r["draw_calls"] or 0) <= b["draws"]
            fails += 0 if ok else 1
            lines.append("| %s | %s | %s | %s | %s | %s | %s | %s |" % (r["track"], r["tod"], r["preset"], r["primitives"], r["draw_calls"], r["frame_ms_avg"], r["frame_ms_p99"], "PASS" if ok else "FAIL"))
        lines.append("")
    if summary["launch"]:
        lines += ["## Race start peak, all passes (car_launch, night, 5 rivals)", "", "| track | preset | run | peak primitives | at s | peak draws | verdict |", "|---|---|---|---|---|---|---|"]
        for r in summary["launch"]:
            if r.get("missing"):
                lines.append("| %s | %s | %d | - | - | - | MISSING |" % (r["track"], r["preset"], r["run"]))
                fails += 1
                continue
            b = BUDGET[r["preset"]]
            ok = r["peak_total"] <= b["primitives"] and r["peak_draws"] <= b["draws"]
            fails += 0 if ok else 1
            lines.append("| %s | %s | %d | %d | %.2f | %d | %s |" % (r["track"], r["preset"], r["run"], r["peak_total"], r["peak_at_s"], r["peak_draws"], "PASS" if ok else "FAIL"))
        lines.append("")
    if summary.get("barcelona"):
        lines += ["## Barcelona city pack (barcelona_tracks)", "", "| frame | preset | primitives | draws | ms avg | ms p99 | verdict |", "|---|---|---|---|---|---|---|"]
        for r in summary["barcelona"]:
            b = BUDGET["low" if str(r["preset"]) == "low" else "high"]
            ok = (r["primitives"] or 0) <= b["primitives"] and (r["draw_calls"] or 0) <= b["draws"]
            fails += 0 if ok else 1
            lines.append("| %s | %s | %s | %s | %s | %s | %s |" % (r["name"], r["preset"], r["primitives"], r["draw_calls"], r["frame_ms_avg"], r["frame_ms_p99"], "PASS" if ok else "FAIL"))
        lines.append("")
    # Prioritised defects: every over-budget or missing cell, worst overrun first (ratio to the budget of its preset).
    defects = []
    for r in summary["tod"] + summary["launch"] + summary.get("barcelona", []):
        pre = "low" if str(r.get("preset")) == "low" else "high"
        b = BUDGET[pre]
        name = r.get("name") or "%s %s%s" % (r.get("track"), r.get("tod", "launch"), (" run %d" % r["run"]) if "run" in r else "")
        if r.get("missing"):
            defects.append((99.0, "%s %s: capture missing (see its log)" % (name, pre)))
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
    lines.append("Cells over budget or missing: %d. Paste this file into GRAPHICS_BENCHMARK.md with the date and machine." % fails)
    summary["fails"] = fails
    json.dump(summary, open(os.path.join(out, "summary.json"), "w", encoding="utf-8"), indent=2)
    open(os.path.join(out, "GPU_VERIFY.md"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
    print("wrote %s (%d cells over budget or missing)" % (os.path.join(out, "GPU_VERIFY.md"), fails))
    return 0 if fails == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
