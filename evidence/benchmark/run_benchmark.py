"""Records the full_race_benchmark scenario under the machine GPU lock and prints the mark index.

Usage: py -3.10 evidence/benchmark/run_benchmark.py desktop|phone [--out <dir>] [--preset high|low] [--stop <mark>] [--godot <exe>]

desktop  1920x1080, preset high (default)
phone    2556x1179 (19.5:9), preset low (default), phone profile + phone HUD + touch pads

Output (default <dir> = %TEMP%/street_empire_bench): bench_<variant>.avi (MJPEG video + PCM audio), bench_<variant>.log
(the Godot log with the BENCH_MARK lines) and bench_<variant>.index.md (tools/bench_index.py --md).

The phone movie needs a project viewport of 2556x1179: the engine movie writer sizes the video from the project's
viewport, not from the window (a 1920x1080 monitor cannot open a 2556 px window). This script therefore writes
game/override.cfg (display/window/size/viewport_width and viewport_height) for the run, opens a window of the same aspect
that fits the monitor, and deletes the file again. The file is never committed.
Exit code: Godot's exit code (0 = the scenario finished with no failure), 3 = no GPU lock.
"""
import os
import subprocess
import sys
import time

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
GODOT = r"C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe"
LOCK = os.path.join(os.environ.get("TEMP", "."), "street_empire_gpu.lock")
LOCK_WAIT_S = 3600
STALE_S = 900  # tools/ui_capture.py treats a lock older than this as a crashed run: this script touches its own
FPS = 30
VARIANTS = {
    "desktop": {"movie": (1920, 1080), "window": "1920x1080", "preset": "high", "args": []},
    "phone": {"movie": (2556, 1179), "window": "1900x876", "preset": "low", "args": ["--phone"]},
}


def acquire() -> bool:
    t0 = time.time()
    while time.time() - t0 < LOCK_WAIT_S:
        try:
            fd = os.open(LOCK, os.O_CREAT | os.O_EXCL | os.O_WRONLY)
            os.write(fd, str(os.getpid()).encode())
            os.close(fd)
            return True
        except FileExistsError:
            try:
                if time.time() - os.path.getmtime(LOCK) > STALE_S:
                    os.remove(LOCK)
                    continue
            except OSError:
                pass
            time.sleep(3.0)
    return False


def opt(argv: list, name: str, default: str) -> str:
    return argv[argv.index(name) + 1] if name in argv else default


def main() -> int:
    argv = sys.argv[1:]
    if not argv or argv[0] not in VARIANTS:
        print(__doc__)
        return 3
    variant = argv[0]
    v = VARIANTS[variant]
    out_dir = opt(argv, "--out", os.path.join(os.environ.get("TEMP", "."), "street_empire_bench"))
    preset = opt(argv, "--preset", v["preset"])
    stop = opt(argv, "--stop", "")
    godot = opt(argv, "--godot", GODOT)
    os.makedirs(out_dir, exist_ok=True)
    base = os.path.join(out_dir, "bench_" + variant)
    override = os.path.join(REPO, "game", "override.cfg")
    if not acquire():
        print("no GPU lock after %d s" % LOCK_WAIT_S)
        return 3
    wrote_override = False
    try:
        if variant == "phone":
            with open(override, "w", encoding="utf-8") as f:
                f.write("[display]\n\nwindow/size/viewport_width=%d\nwindow/size/viewport_height=%d\n" % v["movie"])
            wrote_override = True
        cmd = [godot, "--path", os.path.join(REPO, "game"), "--resolution", v["window"], "--position", "20000,0",
               "--fixed-fps", str(FPS), "--write-movie", base + ".avi", "res://devtools/capture_boot.tscn", "--",
               "--capture=full_race_benchmark", "--with-audio", "--preset=" + preset, "--timeout=420"] + v["args"]
        if stop:
            cmd.append("--stop=" + stop)
        t0 = time.time()
        with open(base + ".log", "w", encoding="utf-8", errors="replace") as log:
            proc = subprocess.Popen(cmd, stdout=log, stderr=subprocess.STDOUT)
            while proc.poll() is None:
                time.sleep(20.0)
                try:
                    os.utime(LOCK)
                except OSError:
                    pass
            rc = proc.returncode
        print("benchmark %s exit %d (%.0f s): %s.avi" % (variant, rc, time.time() - t0, base))
    finally:
        if wrote_override and os.path.exists(override):
            os.remove(override)
        try:
            os.remove(LOCK)
        except OSError:
            pass
    index = subprocess.run([sys.executable, os.path.join(REPO, "tools", "bench_index.py"), base + ".log", "--md"], capture_output=True, text=True)
    with open(base + ".index.md", "w", encoding="utf-8") as f:
        f.write(index.stdout)
    print(index.stdout)
    return rc


if __name__ == "__main__":
    sys.exit(main())
