#!/usr/bin/env python3
"""One in-game audio recording under the machine-wide GPU lock (same lock file as tools/ui_capture.py).

Runs the preview_clip scenario (autopilot hero, 5 mixed rivals) with --with-audio and the engine's movie writer, so the
AVI holds the real game mix (all buses, reverb and the master limiter), then makes a 720p mp4 and a wav, and measures the
master peak and levels with ffmpeg. Output: evidence/audio/wave4/ingame_30s.mp4, ingame_audio_stats.json.

Run: py -3.10 tools/audio_synth/wave4_record.py [--track bogaz] [--tod night] [--seconds 30]
"""
import json
import os
import re
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import ui_capture  # noqa: E402  (the lock and the free-GPU-memory wait live there)

EV = os.path.join(ROOT, "evidence", "audio", "wave4")


def arg(name, default):
    a = sys.argv
    return a[a.index("--" + name) + 1] if "--" + name in a else default


def main():
    track, tod, seconds = arg("track", "bogaz"), arg("tod", "night"), arg("seconds", "30")
    tmp = tempfile.mkdtemp(prefix="w4rec_")
    avi = os.path.join(tmp, "x.avi")
    if not ui_capture.acquire():
        print("no GPU lock")
        return 3
    try:
        t0 = time.time()
        while ui_capture.free_mb() < ui_capture.MIN_FREE_MB and time.time() - t0 < 600:
            time.sleep(5.0)
        cmd = [ui_capture.GODOT, "--path", os.path.join(ROOT, "game"), "--resolution", "1280x720", "--position", "20000,0",
               "--fixed-fps", "30", "--write-movie", avi, "res://devtools/capture_boot.tscn", "--",
               "--capture=preview_clip", f"--track={track}", f"--tod={tod}", f"--seconds={seconds}", "--lead=1", "--with-audio",
               "--timeout=1500"]
        log = os.path.join(tmp, "run.log")
        with open(log, "w", encoding="utf-8", errors="replace") as f:
            rc = subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, timeout=1800).returncode
        text = open(log, encoding="utf-8", errors="replace").read()
        m = re.search(r"PREVIEW_CLIP first=(\d+) last=(\d+)", text)
        print("godot exit", rc, "seconds", round(time.time() - t0), m.group(0) if m else "no PREVIEW_CLIP line")
    finally:
        try:
            os.remove(ui_capture.LOCK)
        except OSError:
            pass
    if not m or not os.path.exists(avi):
        print(text[-1500:])
        return 1
    first, last = int(m.group(1)), int(m.group(2))
    start, dur = first / 30.0, (last - first) / 30.0
    os.makedirs(EV, exist_ok=True)
    mp4 = os.path.join(EV, "ingame_30s.mp4")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{start:.3f}", "-t", f"{dur:.3f}", "-i", avi, "-vf", "scale=1280:720",
                    "-c:v", "libx264", "-preset", "medium", "-crf", "26", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "160k", mp4],
                   check=True)
    wav = os.path.join(tmp, "ingame_30s.wav")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{start:.3f}", "-t", f"{dur:.3f}", "-i", avi, "-vn", "-c:a", "pcm_s16le", wav], check=True)
    stats = subprocess.run(["ffmpeg", "-hide_banner", "-i", wav, "-af", "astats=metadata=0:reset=0,ebur128=peak=true", "-f", "null", "-"],
                           capture_output=True, text=True).stderr
    out = {"clip_start_s": round(start, 2), "clip_s": round(dur, 2), "track": track, "tod": tod, "godot_exit": rc}
    for key, rx in (("overall_peak_db", r"Peak level dB:\s*(-?[\d.]+|-inf)"), ("overall_rms_db", r"RMS level dB:\s*(-?[\d.]+)"),
                    ("true_peak_dbfs", r"Peak:\s*(-?[\d.]+) dBFS"), ("integrated_lufs", r"I:\s*(-?[\d.]+) LUFS")):
        hits = re.findall(rx, stats)
        out[key] = float(hits[-1]) if hits and hits[-1] != "-inf" else None
    with open(os.path.join(EV, "ingame_audio_stats.json"), "w") as f:
        json.dump(out, f, indent=1)
    print(json.dumps(out, indent=1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
