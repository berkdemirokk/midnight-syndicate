"""Updates sha256 and bytes of the vehicle rows of ASSET_MANIFEST.json after a GLB was changed in place (the rest of
each row stays). Run from the repo root:  py -3.10 assets_src/pipeline/rehash_vehicle_rows.py
Same format as tools/asset_factory.py writes (indent 2, ensure_ascii off, LF)."""
import json
import os
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import asset_factory as af  # noqa: E402

path = os.path.join(ROOT, "ASSET_MANIFEST.json")
data = json.load(open(path, encoding="utf-8"))
changed = 0
for r in data["records"]:
    if not r["path"].startswith("game/assets/vehicles/"):
        continue
    full = af._abs(ROOT, r["path"])
    if not os.path.exists(full):
        continue
    sha, n = af.hash_path(full)
    if sha != r["sha256"] or n != r["bytes"]:
        r["sha256"], r["bytes"] = sha, n
        changed += 1
with open(path, "w", encoding="utf-8", newline="\n") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
    f.write("\n")
print("rows updated:", changed)
