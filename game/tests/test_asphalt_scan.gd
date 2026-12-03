extends "res://tests/test_case.gd"
## The road asphalt scan carries no crack that runs through the tile. The road shader repeats the scan every 3 m in
## world space, so the full-height crack of the pristine Poly Haven asphalt_02 printed a straight dark line every 3 m
## along every road (owner, 2026-12-03: "the asphalt should be better"). tools/texture_remove_cracks.py removes it;
## this test fails if the pristine scan comes back (tools/fetch_cc0.py process without the "post" step).

const SCAN: String = "res://assets/textures/cc0/asphalt_02/basecolor.jpg"
const SIZE: int = 512
const DARK: float = 0.6  ## a crack pixel: this share of the median tone or darker (the pristine scan: 41 % of one column)
const LINE_MAX: float = 0.12  ## share of dark pixels allowed in any one column or row (clean scan: 0.03 from dark stones)


func test_no_crack_runs_through_the_tile() -> void:
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(SCAN))
	check(img != null and not img.is_empty(), "cannot read %s" % SCAN)
	if img == null or img.is_empty():
		return
	img.resize(SIZE, SIZE, Image.INTERPOLATE_BILINEAR)
	img.convert(Image.FORMAT_L8)
	var data: PackedByteArray = img.get_data()
	var sorted: PackedByteArray = data.duplicate()
	sorted.sort()
	var limit: float = float(sorted[sorted.size() / 2]) * DARK
	var cols: PackedInt32Array = PackedInt32Array()
	var rows: PackedInt32Array = PackedInt32Array()
	cols.resize(SIZE)
	rows.resize(SIZE)
	for y: int in SIZE:
		for x: int in SIZE:
			if float(data[y * SIZE + x]) < limit:
				cols[x] += 1
				rows[y] += 1
	var worst_col: float = 0.0
	var worst_row: float = 0.0
	for i: int in SIZE:
		worst_col = maxf(worst_col, float(cols[i]) / SIZE)
		worst_row = maxf(worst_row, float(rows[i]) / SIZE)
	check(worst_col <= LINE_MAX, "a crack runs down the tile: %.0f %% of one column is dark (limit %.0f %%)" % [worst_col * 100.0, LINE_MAX * 100.0])
	check(worst_row <= LINE_MAX, "a crack runs across the tile: %.0f %% of one row is dark (limit %.0f %%)" % [worst_row * 100.0, LINE_MAX * 100.0])
	metric("worst_dark_column_share", worst_col)
	metric("worst_dark_row_share", worst_row)
