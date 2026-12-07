#!/usr/bin/env python3
"""Audio CPU and voice count: runs game/devtools/audio_measure.gd (headless, Dummy driver, 60 fps pacing) in several
configurations and reads the CPU time of the whole Godot process (main thread plus the audio mixing thread) from Windows.

Configurations: no audio nodes at all, audio without the reverb, audio with the street reverb; each for SECONDS seconds
with the player and 7 rivals. Result: evidence/audio/wave4/audio_cpu.json (CPU seconds per wall second, as a share of one core).

Run: py -3.10 tools/audio_synth/wave4_measure.py [--seconds 20] [--godot <exe>]
"""
import json
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
GODOT = r"C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64.exe"  # not the console wrapper: it starts the real exe as a child
OUT = os.path.join(ROOT, "evidence", "audio", "wave4", "audio_cpu.json")

CONFIGS = [
    ("no_audio", ["--audio=0"]),
    ("audio_no_reverb", ["--audio=1", "--env=off"]),
    ("audio_street_reverb", ["--audio=1", "--env=street"]),
]


def cpu_seconds(pid):
    import ctypes
    from ctypes import wintypes
    k32 = ctypes.windll.kernel32
    k32.OpenProcess.restype = wintypes.HANDLE
    h = k32.OpenProcess(0x1000, False, pid)  # PROCESS_QUERY_LIMITED_INFORMATION
    c, e, kt, ut = (wintypes.FILETIME() for _ in range(4))
    k32.GetProcessTimes(h, ctypes.byref(c), ctypes.byref(e), ctypes.byref(kt), ctypes.byref(ut))
    k32.CloseHandle(h)
    f = lambda t: ((t.dwHighDateTime << 32) | t.dwLowDateTime) / 1e7
    return f(kt) + f(ut)


def run(seconds, args):
    jp = os.path.join(os.environ.get("TEMP", "."), "audio_measure.json")
    cmd = [GODOT, "--headless", "--path", os.path.join(ROOT, "game"), "-s", "res://devtools/audio_measure.gd", "--",
           f"--seconds={seconds}", f"--out={jp}"] + args
    p = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    t0 = time.time()
    last = 0.0
    while p.poll() is None:
        try:
            last = cpu_seconds(p.pid)
        except Exception:
            pass
        time.sleep(0.2)
    wall = time.time() - t0
    with open(jp) as f:
        res = json.load(f)
    res["process_cpu_s"] = round(last, 2)
    res["wall_s"] = round(wall, 2)
    return res


def main(argv):
    seconds = int(argv[argv.index("--seconds") + 1]) if "--seconds" in argv else 20
    results = {}
    for name, args in CONFIGS:
        r = [run(seconds, args) for _ in range(2)]  # two runs each; the first includes the engine's own start-up
        results[name] = r
    base = min(x["process_cpu_s"] for x in results["no_audio"])
    summary = {}
    for name, rs in results.items():
        best = min(x["process_cpu_s"] for x in rs)
        summary[name] = {"cpu_s": best, "extra_vs_no_audio_s": round(best - base, 2),
                         "extra_core_share_pct": round((best - base) / seconds * 100.0, 1),
                         "max_players_playing": max(x["max_players_playing"] for x in rs),
                         "mean_players_playing": rs[-1]["mean_players_playing"],
                         "max_player_car_players": max(x["max_player_car_players"] for x in rs),
                         "max_player_engine_voices": max(x["max_player_engine_voices"] for x in rs),
                         "mean_frame_ms": rs[-1]["mean_frame_ms"], "max_frame_ms": rs[-1]["max_frame_ms"]}
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w") as f:
        json.dump({"seconds_per_run": seconds, "summary": summary, "runs": results}, f, indent=1)
    print(json.dumps(summary, indent=1))


if __name__ == "__main__":
    main(sys.argv[1:])

