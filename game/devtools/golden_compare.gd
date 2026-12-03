extends SceneTree
## Golden frame comparison (docs/quality/GOLDEN_FRAMES.md). Headless, no Python: the owner's PC takes no pip installs.
##   godot --headless --path game -s res://devtools/golden_compare.gd -- --manifest=<path> --candidate=<dir> [--out=<dir>]
##   godot --headless --path game -s res://devtools/golden_compare.gd -- --suggest [--manifest=<path>] [--out=<dir>]
## Relative paths start at the repository root. Defaults: evidence/golden/manifest.json and evidence/tmp/golden_compare.
## For every manifest frame: loads the golden (the file on disk when its sha256 matches, else the pinned commit through
## `git archive`, because a capture run overwrites evidence/screens), finds the candidate under --candidate, writes a
## side-by-side PNG (golden left, candidate right, same height), measures the named regions of both and checks the
## candidate against the frame's ranges. Writes <out>/golden_report.json.
## Exit 0: every range holds. Exit 1: a range is broken, a candidate is missing or unlit, or a golden cannot be
## verified. Exit 2: bad arguments or manifest.
## --suggest writes <out>/manifest_suggested.json: the manifest with sha256 and ranges recomputed from the goldens
## (re-baselining). The metrics are tripwires. A person looks at every side-by-side: the picture decides.

const DEFAULT_MANIFEST: String = "evidence/golden/manifest.json"
const DEFAULT_OUT: String = "evidence/tmp/golden_compare"
const SCREENS_PREFIX: String = "evidence/screens/"  ## where the capture harness writes <scenario>/<shot>.png
const REPORT_NAME: String = "golden_report.json"
const SUGGEST_NAME: String = "manifest_suggested.json"
const SIDE_SUFFIX: String = "__golden_left__candidate_right.png"
const GIT_ZIP_NAME: String = ".golden_from_git.zip"
const GAP_PX: int = 8  ## dark strip between the two halves of a side-by-side
const CLIP_LEVEL: int = 250  ## an 8-bit channel at or above this counts as clipped
const MIN_REGION_PX: int = 2
## --suggest: half-width of a suggested luma range, the headroom above the golden's clipped share, and how far the
## sharpness may fall below the golden's (a share of it). A manifest or region "tolerance" overrides these.
const DEFAULT_TOLERANCE: Dictionary = {"luma_mean": 0.05, "luma_p10": 0.05, "luma_p90": 0.06, "clipped": 0.03, "sharpness_rel": 0.3}
const EXIT_OK: int = 0
const EXIT_FAIL: int = 1
const EXIT_USAGE: int = 2
const STATUS_OK: String = "ok"
const STATUS_RANGE: String = "range_broken"
const STATUS_NO_CANDIDATE: String = "candidate_missing"
const STATUS_UNLIT: String = "candidate_unlit"
const STATUS_NO_GOLDEN: String = "golden_unavailable"

var _repo: String = ""
var _out: String = ""


func _initialize() -> void:
	_repo = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var manifest_path: String = DEFAULT_MANIFEST
	var candidate_dir: String = ""
	var out_dir: String = DEFAULT_OUT
	var suggest: bool = false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--manifest="):
			manifest_path = a.trim_prefix("--manifest=")
		elif a.begins_with("--candidate="):
			candidate_dir = a.trim_prefix("--candidate=")
		elif a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
		elif a == "--suggest":
			suggest = true
		else:
			print("[GOLDEN] unknown argument %s" % a)
			quit(EXIT_USAGE)
			return
	manifest_path = _abs(manifest_path)
	_out = _abs(out_dir)
	var manifest: Dictionary = _read_json(manifest_path)
	if not (manifest.get("frames") is Array) or (manifest["frames"] as Array).is_empty():
		print("[GOLDEN] no frames in manifest %s" % manifest_path)
		quit(EXIT_USAGE)
		return
	if not suggest and candidate_dir.is_empty():
		print("[GOLDEN] --candidate=<dir> is required (the folder that holds <scenario>/<shot>.png of the build under review)")
		quit(EXIT_USAGE)
		return
	if DirAccess.make_dir_recursive_absolute(_out) != OK:
		print("[GOLDEN] cannot create %s" % _out)
		quit(EXIT_USAGE)
		return
	quit(_suggest(manifest) if suggest else _compare(manifest, manifest_path, _abs(candidate_dir)))


## Compare mode ---------------------------------------------------------------

func _compare(manifest: Dictionary, manifest_path: String, candidate_dir: String) -> int:
	var frames: Array = []
	var counts: Dictionary = {STATUS_OK: 0, STATUS_RANGE: 0, STATUS_NO_CANDIDATE: 0, STATUS_UNLIT: 0, STATUS_NO_GOLDEN: 0}
	for entry: Variant in manifest["frames"]:
		if not (entry is Dictionary):
			continue
		var row: Dictionary = _compare_frame(entry as Dictionary, candidate_dir)
		counts[row["status"]] = int(counts[row["status"]]) + 1
		frames.append(row)
		_print_frame(row)
	var failed: int = frames.size() - int(counts[STATUS_OK])
	var code: int = EXIT_OK if failed == 0 else EXIT_FAIL
	_write_json(_out.path_join(REPORT_NAME), {
		"manifest": manifest_path,
		"candidate_dir": candidate_dir,
		"generated": Time.get_datetime_string_from_system(true) + "Z",
		"ranges_status": String(manifest.get("ranges_status", "")),
		"note": "Metrics are tripwires. Open every side-by-side: the picture decides.",
		"summary": counts,
		"exit": code,
		"frames": frames,
	})
	print("[GOLDEN] %d frames: %d ok, %d range broken, %d candidate missing, %d candidate unlit, %d golden unavailable" % [
		frames.size(), counts[STATUS_OK], counts[STATUS_RANGE], counts[STATUS_NO_CANDIDATE], counts[STATUS_UNLIT], counts[STATUS_NO_GOLDEN]])
	print("[GOLDEN] side-by-sides and %s are in %s. Metrics are tripwires: the picture decides. exit=%d" % [REPORT_NAME, _out, code])
	return code


func _compare_frame(entry: Dictionary, candidate_dir: String) -> Dictionary:
	var id: String = String(entry.get("id", ""))
	var row: Dictionary = {"id": id, "golden": String(entry.get("golden", "")), "preset": String(entry.get("preset", "")), "warnings": [], "regions": []}
	var warnings: Array = row["warnings"]
	var golden: Dictionary = _load_golden(entry)
	row["golden_source"] = String(golden.get("source", ""))
	if golden.get("image") == null:
		row["status"] = STATUS_NO_GOLDEN
		row["error"] = String(golden.get("error", ""))
		return row
	var g_img: Image = golden["image"]
	row["golden_size"] = [g_img.get_width(), g_img.get_height()]
	if String(entry.get("sha256", "")).is_empty():
		warnings.append("golden is not pinned: the manifest entry has no sha256")
	var cand_path: String = _find_candidate(entry, candidate_dir)
	if cand_path.is_empty():
		row["status"] = STATUS_NO_CANDIDATE
		row["error"] = "none of %s under %s" % [str(_candidate_names(entry)), candidate_dir]
		return row
	var cand_bytes: PackedByteArray = FileAccess.get_file_as_bytes(cand_path)
	var c_img: Image = _image_from_bytes(cand_bytes, cand_path)
	if c_img == null:
		row["status"] = STATUS_NO_CANDIDATE
		row["error"] = "cannot read %s" % cand_path
		return row
	row["candidate"] = cand_path
	row["candidate_size"] = [c_img.get_width(), c_img.get_height()]
	row["identical_to_golden"] = _sha256(cand_bytes) == String(golden["sha256"])
	var size_mismatch: bool = c_img.get_size() != g_img.get_size()
	row["size_mismatch"] = size_mismatch
	if size_mismatch:
		warnings.append("candidate is %dx%d, golden %dx%d: sharpness ranges are not checked" % [c_img.get_width(), c_img.get_height(), g_img.get_width(), g_img.get_height()])
	var unlit: bool = _read_sidecar(cand_path, row, warnings)

	var side: Image = _side_by_side(g_img, c_img)
	var side_name: String = id + SIDE_SUFFIX
	if side.save_png(_out.path_join(side_name)) == OK:
		row["side_by_side"] = side_name
	else:
		warnings.append("cannot write %s" % side_name)

	var skip: PackedStringArray = PackedStringArray(["sharpness"]) if size_mismatch else PackedStringArray()
	var broken_total: int = 0
	var regions: Array = row["regions"]
	for r: Variant in entry.get("regions", []):
		if not (r is Dictionary):
			continue
		var region: Dictionary = r
		var g_rect: Rect2i = pixel_rect(region.get("rect", []), g_img.get_size())
		var c_rect: Rect2i = pixel_rect(region.get("rect", []), c_img.get_size())
		var c_metrics: Dictionary = region_metrics(c_img, c_rect)
		var ranges: Dictionary = region.get("ranges", {})
		var broken: PackedStringArray = check_ranges(c_metrics, ranges, skip)
		broken_total += broken.size()
		regions.append({
			"name": String(region.get("name", "")),
			"rect": region.get("rect", []),
			"golden_px": [g_rect.position.x, g_rect.position.y, g_rect.size.x, g_rect.size.y],
			"candidate_px": [c_rect.position.x, c_rect.position.y, c_rect.size.x, c_rect.size.y],
			"golden": region_metrics(g_img, g_rect),
			"candidate": c_metrics,
			"ranges": ranges,
			"broken": Array(broken),
		})
	if unlit:
		row["status"] = STATUS_UNLIT
		row["error"] = "the candidate's sidecar says lighting_valid false (llvmpipe without GALLIVM_PERF=nopt): not look evidence"
	else:
		row["status"] = STATUS_RANGE if broken_total > 0 else STATUS_OK
	return row


## Reads <candidate>.json when the capture harness wrote one. Returns true when it marks the frame as unlit.
func _read_sidecar(cand_path: String, row: Dictionary, warnings: Array) -> bool:
	var side_path: String = cand_path.get_basename() + ".json"
	if not FileAccess.file_exists(side_path):
		warnings.append("no sidecar JSON next to the candidate: preset and renderer are unknown")
		return false
	var side: Dictionary = _read_json(side_path)
	var render: Dictionary = side.get("render", {}) if side.get("render") is Dictionary else {}
	var cand_preset: String = String(render.get("preset", side.get("preset", "")))
	row["candidate_preset"] = cand_preset
	if not render.is_empty():
		row["candidate_render"] = render
	if not cand_preset.is_empty() and not String(row["preset"]).is_empty() and cand_preset != String(row["preset"]):
		warnings.append("candidate preset is %s, the golden is %s" % [cand_preset, row["preset"]])
	if bool(render.get("software_renderer", false)):
		warnings.append("candidate is a CPU frame (%s): look only, never performance" % String(render.get("adapter", "")))
	return render.has("lighting_valid") and not bool(render["lighting_valid"])


func _print_frame(row: Dictionary) -> void:
	var tail: String = ""
	if row.get("identical_to_golden", false):
		tail = " (the candidate is the golden file itself)"
	elif row.has("error"):
		tail = ": " + String(row["error"])
	print("[GOLDEN] %s: %s%s" % [row["id"], String(row["status"]).to_upper(), tail])
	for w: Variant in row["warnings"]:
		print("[GOLDEN]   note: %s" % String(w))
	for r: Variant in row["regions"]:
		for b: Variant in (r as Dictionary)["broken"]:
			print("[GOLDEN]   %s: %s" % [(r as Dictionary)["name"], String(b)])


## Suggest mode ---------------------------------------------------------------

## Re-baselining helper: the same manifest with each frame's sha256 and every region's ranges recomputed from the
## golden. A person reads the result, tightens or opens ranges by hand and copies it over the manifest.
func _suggest(manifest: Dictionary) -> int:
	var out: Dictionary = manifest.duplicate(true)
	var base_tol: Dictionary = DEFAULT_TOLERANCE.duplicate()
	if manifest.get("tolerance") is Dictionary:
		base_tol.merge(manifest["tolerance"] as Dictionary, true)
	var missing: int = 0
	for entry: Variant in out["frames"]:
		if not (entry is Dictionary):
			continue
		var frame: Dictionary = entry
		var golden: Dictionary = _load_golden(frame)
		if golden.get("image") == null:
			print("[GOLDEN] %s: %s: %s" % [frame.get("id", ""), STATUS_NO_GOLDEN.to_upper(), golden.get("error", "")])
			missing += 1
			continue
		var img: Image = golden["image"]
		frame["sha256"] = String(golden["sha256"])
		frame["size"] = [img.get_width(), img.get_height()]
		for r: Variant in frame.get("regions", []):
			if not (r is Dictionary):
				continue
			var region: Dictionary = r
			var tol: Dictionary = base_tol.duplicate()
			if region.get("tolerance") is Dictionary:
				tol.merge(region["tolerance"] as Dictionary, true)
			var m: Dictionary = region_metrics(img, pixel_rect(region.get("rect", []), img.get_size()))
			region["golden"] = m
			region["ranges"] = suggested_ranges(m, tol)
		print("[GOLDEN] %s: measured %d regions (%s)" % [frame.get("id", ""), (frame.get("regions", []) as Array).size(), golden["source"]])
	var path: String = _out.path_join(SUGGEST_NAME)
	_write_json(path, out)
	print("[GOLDEN] wrote %s. Read it, adjust the ranges, then copy it over the manifest. exit=%d" % [path, EXIT_FAIL if missing > 0 else EXIT_OK])
	return EXIT_FAIL if missing > 0 else EXIT_OK


## Luma stays within a band around the golden, clipping may not grow past the headroom, sharpness may not fall below
## a share of the golden's. Sharper and less clipped never trip.
static func suggested_ranges(m: Dictionary, tol: Dictionary) -> Dictionary:
	var ranges: Dictionary = {}
	for key: String in ["luma_mean", "luma_p10", "luma_p90"]:
		var t: float = float(tol.get(key, 0.05))
		ranges[key] = [snappedf(maxf(float(m[key]) - t, 0.0), 0.0001), snappedf(minf(float(m[key]) + t, 1.0), 0.0001)]
	ranges["clipped"] = [null, snappedf(minf(float(m["clipped"]) + float(tol.get("clipped", 0.03)), 1.0), 0.0001)]
	ranges["sharpness"] = [snappedf(float(m["sharpness"]) * (1.0 - float(tol.get("sharpness_rel", 0.3))), 0.0001), null]
	return ranges


## Metrics --------------------------------------------------------------------

## Pixel rectangle of a manifest rect [x0, y0, x1, y1] given as fractions of the frame, so one rect serves frames of
## any size. A missing or malformed rect means the whole frame.
static func pixel_rect(norm: Variant, size: Vector2i) -> Rect2i:
	var full := Rect2i(Vector2i.ZERO, size)
	if not (norm is Array) or (norm as Array).size() != 4:
		return full
	var a: Array = norm
	var x0: int = clampi(int(floor(float(a[0]) * size.x)), 0, maxi(size.x - MIN_REGION_PX, 0))
	var y0: int = clampi(int(floor(float(a[1]) * size.y)), 0, maxi(size.y - MIN_REGION_PX, 0))
	var x1: int = clampi(int(ceil(float(a[2]) * size.x)), x0 + MIN_REGION_PX, size.x)
	var y1: int = clampi(int(ceil(float(a[3]) * size.y)), y0 + MIN_REGION_PX, size.y)
	return Rect2i(x0, y0, x1 - x0, y1 - y0).intersection(full)


## Display-referred numbers of one region of an RGB8 image, all in 0..1: mean luma (Rec. 709 weights on the stored
## sRGB bytes), its 10th and 90th percentile, the share of pixels with a channel at CLIP_LEVEL or above, and the mean
## luma step to the right and lower neighbour (sharpness: falls when the frame is blurred or upscaled).
static func region_metrics(img: Image, rect: Rect2i) -> Dictionary:
	var w: int = rect.size.x
	var h: int = rect.size.y
	var n: int = w * h
	if n <= 0:
		return {"luma_mean": 0.0, "luma_p10": 0.0, "luma_p90": 0.0, "clipped": 0.0, "sharpness": 0.0}
	var data: PackedByteArray = img.get_region(rect).get_data()
	var luma := PackedByteArray()
	luma.resize(n)
	var hist := PackedInt32Array()
	hist.resize(256)
	var total: int = 0
	var clipped: int = 0
	var i: int = 0
	for p: int in n:
		var r: int = data[i]
		var g: int = data[i + 1]
		var b: int = data[i + 2]
		i += 3
		var l: int = (54 * r + 183 * g + 19 * b) >> 8  # 0.2126, 0.7152, 0.0722 in 1/256 steps
		luma[p] = l
		hist[l] += 1
		total += l
		if r >= CLIP_LEVEL or g >= CLIP_LEVEL or b >= CLIP_LEVEL:
			clipped += 1
	var grad: int = 0
	for y: int in h - 1:
		var row: int = y * w
		for x: int in w - 1:
			var c: int = luma[row + x]
			grad += absi(luma[row + x + 1] - c) + absi(luma[row + w + x] - c)
	var steps: int = maxi((w - 1) * (h - 1), 1)
	return {
		"luma_mean": snappedf(total / (255.0 * n), 0.0001),
		"luma_p10": snappedf(_percentile(hist, n, 0.10) / 255.0, 0.0001),
		"luma_p90": snappedf(_percentile(hist, n, 0.90) / 255.0, 0.0001),
		"clipped": snappedf(float(clipped) / n, 0.0001),
		"sharpness": snappedf(grad / (255.0 * steps), 0.0001),
	}


static func _percentile(hist: PackedInt32Array, n: int, share: float) -> int:
	var need: int = int(ceil(share * n))
	var seen: int = 0
	for level: int in hist.size():
		seen += hist[level]
		if seen >= need:
			return level
	return hist.size() - 1


## One line per metric that leaves its range. A range is [low, high]; null leaves that side open.
static func check_ranges(metrics: Dictionary, ranges: Dictionary, skip: PackedStringArray) -> PackedStringArray:
	var broken := PackedStringArray()
	for key: Variant in ranges.keys():
		var metric: String = String(key)
		var pair: Variant = ranges[key]
		if skip.has(metric) or not metrics.has(metric) or not (pair is Array) or (pair as Array).size() != 2:
			continue
		var v: float = float(metrics[metric])
		var lo: Variant = (pair as Array)[0]
		var hi: Variant = (pair as Array)[1]
		if lo != null and v < float(lo):
			broken.append("%s %.4f is below %.4f" % [metric, v, float(lo)])
		elif hi != null and v > float(hi):
			broken.append("%s %.4f is above %.4f" % [metric, v, float(hi)])
	return broken


## Golden left, candidate right, the candidate scaled to the golden's height.
func _side_by_side(golden: Image, candidate: Image) -> Image:
	var gh: int = golden.get_height()
	var right: Image = candidate
	if candidate.get_height() != gh:
		right = candidate.duplicate() as Image
		var cw: int = maxi(int(round(candidate.get_width() * float(gh) / candidate.get_height())), 1)
		right.resize(cw, gh, Image.INTERPOLATE_LANCZOS)
	var out: Image = Image.create(golden.get_width() + GAP_PX + right.get_width(), gh, false, Image.FORMAT_RGB8)
	out.fill(Color(0.05, 0.05, 0.05))
	out.blit_rect(golden, Rect2i(Vector2i.ZERO, golden.get_size()), Vector2i.ZERO)
	out.blit_rect(right, Rect2i(Vector2i.ZERO, right.get_size()), Vector2i(golden.get_width() + GAP_PX, 0))
	return out


## Files ----------------------------------------------------------------------

## The golden of a manifest entry as {image, sha256, source} or {error}. The file on disk counts only when its sha256
## is the pinned one; otherwise the pinned commit is read from git, so a capture that overwrote the file cannot pass
## as its own reference.
func _load_golden(entry: Dictionary) -> Dictionary:
	var rel: String = String(entry.get("golden", ""))
	var want: String = String(entry.get("sha256", "")).to_lower()
	var commit: String = String(entry.get("commit", ""))
	if rel.is_empty():
		return {"error": "the manifest entry has no golden path"}
	var path: String = _abs(rel)
	var disk_note: String = "%s is missing" % rel
	if FileAccess.file_exists(path):
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		var have: String = _sha256(bytes)
		if want.is_empty() or have == want:
			var img: Image = _image_from_bytes(bytes, path)
			return {"image": img, "sha256": have, "source": "worktree"} if img != null else {"error": "cannot decode %s" % rel}
		disk_note = "%s on disk is not the pinned frame (sha256 %s...)" % [rel, have.left(12)]
	if commit.is_empty() or want.is_empty():
		return {"error": disk_note + " and the entry pins no commit"}
	var from_git: PackedByteArray = _bytes_from_git(commit, rel)
	if from_git.is_empty():
		return {"error": disk_note + "; git archive %s could not supply it (shallow clone or wrong commit?)" % commit.left(8)}
	if _sha256(from_git) != want:
		return {"error": disk_note + "; %s:%s does not have the pinned sha256 either" % [commit.left(8), rel]}
	var git_img: Image = _image_from_bytes(from_git, rel)
	return {"image": git_img, "sha256": want, "source": "git:" + commit.left(8)} if git_img != null else {"error": "cannot decode %s:%s" % [commit.left(8), rel]}


## One file of a commit, without touching the working tree: git writes a one-file zip, ZIPReader unpacks it.
func _bytes_from_git(commit: String, rel: String) -> PackedByteArray:
	var zip_path: String = _out.path_join(GIT_ZIP_NAME)
	var output: Array = []
	var code: int = OS.execute("git", ["-C", _repo, "archive", "--format=zip", "-0", "--output=" + zip_path, commit, rel], output, true)
	var bytes := PackedByteArray()
	if code == OK and FileAccess.file_exists(zip_path):
		var zip := ZIPReader.new()
		if zip.open(zip_path) == OK:
			bytes = zip.read_file(rel)
			zip.close()
	if FileAccess.file_exists(zip_path):
		DirAccess.remove_absolute(zip_path)
	return bytes


func _candidate_names(entry: Dictionary) -> PackedStringArray:
	var names := PackedStringArray()
	var c: Variant = entry.get("candidate")
	if c is String and not (c as String).is_empty():
		names.append(c as String)
	elif c is Array:
		for item: Variant in c as Array:
			names.append(String(item))
	if names.is_empty():
		var rel: String = String(entry.get("golden", ""))
		names.append(rel.trim_prefix(SCREENS_PREFIX) if rel.begins_with(SCREENS_PREFIX) else rel.get_file())
	return names


## First existing candidate file of the entry under dir, or "".
func _find_candidate(entry: Dictionary, dir: String) -> String:
	for candidate_name: String in _candidate_names(entry):
		var path: String = dir.path_join(candidate_name)
		if FileAccess.file_exists(path):
			return path
	return ""


func _image_from_bytes(bytes: PackedByteArray, path: String) -> Image:
	var img := Image.new()
	var err: int = ERR_FILE_UNRECOGNIZED
	match path.get_extension().to_lower():
		"png":
			err = img.load_png_from_buffer(bytes)
		"jpg", "jpeg":
			err = img.load_jpg_from_buffer(bytes)
		"webp":
			err = img.load_webp_from_buffer(bytes)
	if err != OK or img.is_empty():
		return null
	img.convert(Image.FORMAT_RGB8)
	return img


func _sha256(bytes: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode()


func _abs(path: String) -> String:
	return path.simplify_path() if path.is_absolute_path() else _repo.path_join(path).simplify_path()


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _write_json(path: String, data: Dictionary) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		print("[GOLDEN] cannot write %s" % path)
		return
	f.store_string(JSON.stringify(data, "  ", false) + "\n")  # false: keep the manifest's key order
	f.close()
