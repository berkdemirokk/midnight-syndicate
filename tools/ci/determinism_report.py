#!/usr/bin/env python3
"""Compare generated files against the committed versions: sha256 of each, written as a report.

Usage: determinism_report.py <report.md> <paths or @listfile...>   (paths are files or folders, relative to the repo root)
Run it AFTER the build step, with the committed state available through `git show HEAD:<path>`.
Reports, per file: committed sha256 (or 'not committed'), generated sha256, same / different.
Exit code is always 0: a difference is information (Blender output can legitimately vary), not a failure.
Also prints the total size of the listed files; exit 3 only on usage errors.
"""
import hashlib
import subprocess
import sys
from pathlib import Path


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def committed(path: str):
    r = subprocess.run(["git", "show", f"HEAD:{path}"], capture_output=True)
    return r.stdout if r.returncode == 0 else None


def main() -> int:
    if len(sys.argv) < 3:
        print(__doc__)
        return 3
    out = Path(sys.argv[1])
    files = []
    args = []
    for a in sys.argv[2:]:
        if a.startswith("@"):  # @listfile: one path per line
            args += [ln.strip() for ln in Path(a[1:]).read_text(encoding="utf-8").splitlines() if ln.strip()]
        else:
            args.append(a)
    for a in args:
        p = Path(a)
        if p.is_dir():
            files += sorted(q for q in p.rglob("*") if q.is_file())
        elif p.is_file():
            files.append(p)
    rows, total, same, diff, new = [], 0, 0, 0, 0
    for f in files:
        data = f.read_bytes()
        total += len(data)
        old = committed(f.as_posix())
        if old is None:
            new += 1
            status, o = "not committed", "-"
        else:
            o = sha(old)
            status = "same" if o == sha(data) else "DIFFERENT"
            same += status == "same"
            diff += status != "same"
        rows.append(f"| {f.as_posix()} | {len(data)} | {o[:16]} | {sha(data)[:16]} | {status} |")
    lines = ["# Determinism report", "",
             f"files: {len(files)}, same: {same}, different: {diff}, not committed: {new}, total bytes: {total}", "",
             "| file | bytes | committed sha256 | generated sha256 | status |", "|---|---|---|---|---|"] + rows
    out.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"{len(files)} files, {same} same, {diff} different, {new} not committed, {total} bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
