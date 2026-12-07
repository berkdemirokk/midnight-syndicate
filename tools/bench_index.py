"""Index of a full_race_benchmark recording: reads the BENCH_MARK lines from the Godot log and prints a timestamp table.

Usage: py -3.10 tools/bench_index.py <godot log> [--md] [--json] [--fps 30]

The scenario (game/devtools/scenarios/full_race_benchmark.gd) prints
    BENCH_INFO fps=30 preset=high phone=false size=1920x1080 event=ortakoy_night car=noctra_sable
    BENCH_MARK <name> frame=<n> t=<s> [key=value ...]
n is the engine movie frame (the frame number in the AVI, counted from 0) and t = n / fps in seconds.
--fps recomputes t from the frames for a run whose log has no BENCH_INFO or a wrong fps.
--md prints a Markdown table for evidence/benchmark/README.md, --json a machine-readable list.
Exit code 0 when the marks of a complete run are all there, 1 when some are missing, 2 for an unreadable log.
"""
import json
import re
import sys

REQUIRED = ["menu", "garage", "hero_selected", "event_select", "loading", "grid", "countdown", "go", "first_shift",
            "drift_start", "drift_end", "nitro_start", "nitro_end", "finish_line", "finish", "results"]
MARK = re.compile(r"BENCH_MARK (\S+) frame=(\d+) t=([\d.]+)(.*)$")
INFO = re.compile(r"BENCH_INFO (.*)$")


def read_text(path: str) -> str:
    raw = open(path, "rb").read()
    if raw[:2] in (b"\xff\xfe", b"\xfe\xff"):  # PowerShell 5 redirects write UTF-16
        return raw.decode("utf-16", errors="replace")
    return raw.decode("utf-8", errors="replace")


def parse(text: str) -> tuple:
    info = {}
    marks = []
    for line in text.splitlines():
        line = line.strip()
        m = MARK.search(line)
        if m:
            extra = dict(kv.split("=", 1) for kv in m.group(4).split() if "=" in kv)
            marks.append({"name": m.group(1), "frame": int(m.group(2)), "t": float(m.group(3)), "extra": extra})
            continue
        i = INFO.search(line)
        if i:
            info = dict(kv.split("=", 1) for kv in i.group(1).split() if "=" in kv)
    return info, marks


def stamp(t: float) -> str:
    return "%d:%05.2f" % (int(t // 60), t % 60)


def main() -> int:
    argv = sys.argv[1:]
    fps = None
    if "--fps" in argv:
        k = argv.index("--fps")
        fps = float(argv[k + 1])
        del argv[k:k + 2]
    args = [a for a in argv if not a.startswith("--")]
    flags = [a for a in argv if a.startswith("--")]
    if not args:
        print(__doc__)
        return 2
    try:
        info, marks = parse(read_text(args[0]))
    except OSError as e:
        print("cannot read log: %s" % e)
        return 2
    if fps is None and info.get("fps"):
        fps = float(info["fps"])
    if fps:
        for m in marks:
            m["t"] = round(m["frame"] / fps, 2)
    if "--json" in flags:
        print(json.dumps({"info": info, "marks": marks}, indent=2))
    else:
        md = "--md" in flags
        if info:
            print(("`%s`" if md else "%s") % " ".join("%s=%s" % kv for kv in info.items()))
            print()
        rows = []
        prev = None
        for m in marks:
            rows.append((m["name"], m["frame"], stamp(m["t"]), "+%.2f" % (m["t"] - prev) if prev is not None else "", " ".join("%s=%s" % kv for kv in m["extra"].items())))
            prev = m["t"]
        if md:
            print("| mark | frame | time | since previous (s) | detail |")
            print("|---|---|---|---|---|")
            for r in rows:
                print("| %s | %d | %s | %s | %s |" % r)
        else:
            w = max([len(r[0]) for r in rows] + [4])
            print("%-*s  %7s  %8s  %8s  %s" % (w, "mark", "frame", "time", "since", "detail"))
            for r in rows:
                print("%-*s  %7d  %8s  %8s  %s" % (w, r[0], r[1], r[2], r[3], r[4]))
    names = {m["name"] for m in marks}
    missing = [n for n in REQUIRED if n not in names]
    if missing:
        print("\nMISSING marks: " + ", ".join(missing))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
