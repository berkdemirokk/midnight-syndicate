extends "res://tests/test_case.gd"
## Race HUD draw count (headless stand-in for the GPU count): the HUD frame paints every untextured shape as one
## triangle array, the dots as one batch, the arrow as one array and the text as one batch per outline pass, size and
## font file. RaceHUD.draw_count() adds the other visible canvas items under the HUD layer (speed lines while they
## show). Model count in this test's race state, 2026-12-02: 44 before (fq/integration a0362056: 10 rect-pass,
## 9 line-pass and 3 dot-pass commands, 22 text batches), 13 after. The GPU counter measured 33 to 34 HUD draws before
## (GRAPHICS_BENCHMARK.md), so the model is an upper bound, not a GPU number.

const MOCK_RACE: String = "res://devtools/scenarios/ui_mock_race.gd"
const HUD_SCENE: String = "res://ui/hud/race_hud.tscn"
const SPEED_SCENE: String = "res://fx/speed_lines.tscn"
const POPUP_EXTRA: int = 4  ## drift and wrong-way popups: a slanted 40 px face (2 text batches) and the scaled countdown


func _make(rivals: int) -> Array:
	var race = load(MOCK_RACE).new()
	var car := ArcadeCar.new()
	for i: int in rivals:
		var r := ArcadeCar.new()
		race.rivals.append(r)
		race.fake_progress[r.get_instance_id()] = 0.1 * float(i + 1)
	race.rivals.append(car)
	race.fake_cars = rivals + 1
	race.fake_position = 3
	race.fake_lap = 2
	race.total_laps = 3
	race.fake_best = 62.4
	race.fake_lap_time = 31.0
	var hud: RaceHUD = add((load(HUD_SCENE) as PackedScene).instantiate()) as RaceHUD
	var speed: SpeedLines = (load(SPEED_SCENE) as PackedScene).instantiate() as SpeedLines
	hud.find_child("SpeedFx", true, false).add_child(speed)
	return [hud, car, race, speed]


func test_race_hud_draws_stay_under_budget() -> void:
	var made: Array = _make(7)
	var hud: RaceHUD = made[0]
	var car: ArcadeCar = made[1]
	var speed: SpeedLines = made[3]
	await frames(2)
	hud.bind(car, made[2], null)
	car.speed_kmh = 142.0
	car.gear = 4
	car.rpm_norm = 0.9
	car.nitro_amount = 0.6
	speed.set_speed(car.speed_kmh, false)
	await frames(3)
	var n: int = hud.draw_count()
	print("HUD draw_count (race, 8 cars): %d" % n)
	check(n > 3, "HUD painted nothing: draw_count %d (did _draw run?)" % n)
	check(n <= RaceHUD.HUD_DRAW_BUDGET, "HUD draws %d over budget %d" % [n, RaceHUD.HUD_DRAW_BUDGET])
	check(not speed.get_child(0).visible, "idle speed lines still draw a full-screen rect")
	# Nitro at speed: the speed lines show and count, the popups add their own faces; still a bounded total.
	car.nitro_active = true
	car.is_drifting = true
	car.drift_score = 1240.0
	car.drift_started.emit()
	speed.set_speed(200.0, true)
	await frames(3)
	var busy: int = hud.draw_count()
	print("HUD draw_count (nitro + drift popup): %d" % busy)
	check(speed.get_child(0).visible, "speed lines hidden while they should show")
	check(busy <= RaceHUD.HUD_DRAW_BUDGET + POPUP_EXTRA, "busy HUD draws %d over %d" % [busy, RaceHUD.HUD_DRAW_BUDGET + POPUP_EXTRA])
	var nodes: Array[Node] = [hud]
	nodes.append_array((made[2] as Object).get("rivals"))
	await cleanup(nodes)


func test_text_sort_groups_font_files() -> void:
	var texts: Array[HudText] = []
	for kind: String in ["tracked", "digits", "tracked", "bold", "digits", "display"]:
		texts.append(HudText.new(kind, 20, MSTheme.PEARL, true))
	HudText.sort_for_batching(texts)
	var changes: int = 0
	for i: int in range(1, texts.size()):
		if texts[i].atlas_key != texts[i - 1].atlas_key:
			changes += 1
	check(changes == 2, "one size, three font files: %d font changes after sorting, want 2" % changes)


func test_tris_order_and_counts() -> void:
	var t := HudTris.new()
	t.rect(Rect2(0, 0, 10, 10), Color.RED)
	check(t.indices.size() == 6 and t.points.size() == 4, "rect is two triangles")
	t.multiline(PackedVector2Array([Vector2(0, 0), Vector2(10, 0)]), Color.WHITE, 2.0, true)
	check(t.indices.size() == 6 + 6 + 24, "an antialiased segment is a core quad and a feather ring")
	check(t.colors[4].a == 1.0 and t.colors[8].a == 0.0, "feather fades to clear")


## The ellipse used for the countdown's light pool: one fan, both radii honoured.
func test_tris_ellipse_keeps_both_radii() -> void:
	var t := HudTris.new()
	t.ellipse(Vector2(10.0, 10.0), Vector2(20.0, 8.0), Color.WHITE, 12)
	check(t.points.size() == 12 and t.indices.size() == 30, "a 12-segment ellipse is 12 points, 10 triangles")
	var widest: float = 0.0
	var tallest: float = 0.0
	for p: Vector2 in t.points:
		widest = maxf(widest, absf(p.x - 10.0))
		tallest = maxf(tallest, absf(p.y - 10.0))
	check(is_equal_approx(widest, 20.0) and is_equal_approx(tallest, 8.0), "ellipse keeps its two radii (%.1f, %.1f)" % [widest, tallest])
