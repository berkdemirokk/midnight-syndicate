extends "res://tests/test_case.gd"
## Garage upgrade preview: the stats after one more level rise only for the stats that part affects,
## equal the stats of really owning that level, and a maxed part previews nothing new.

const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"


func test_preview_matches_owning_the_next_level() -> void:
	var spec: CarSpec = load(SPEC_PATH) as CarSpec
	var owned: Dictionary = {"engine": 1, "tires": 0, "nitro": 0, "weight": 0}
	var now: Dictionary = GarageStats.compute(spec, owned)
	var prev: Dictionary = GarageStats.preview_next(spec, owned, "tires")
	var real: Dictionary = GarageStats.compute(spec, {"engine": 1, "tires": 1, "nitro": 0, "weight": 0})
	for s: String in ["speed", "accel", "handling", "nitro"]:
		check(absf(float(prev[s]) - float(real[s])) < 0.000001, "preview of tires equals owning tires 1 (%s)" % s)
	check(float(prev["handling"]) > float(now["handling"]), "tyres preview raises handling")
	check(is_equal_approx(float(prev["speed"]), float(now["speed"])), "tyres preview leaves top speed alone")
	check(is_equal_approx(float(prev["nitro"]), float(now["nitro"])), "tyres preview leaves nitro alone")


func test_preview_of_engine_and_weight_moves_speed_and_acceleration() -> void:
	var spec: CarSpec = load(SPEC_PATH) as CarSpec
	var base: Dictionary = {"engine": 0, "tires": 0, "nitro": 0, "weight": 0}
	var now: Dictionary = GarageStats.compute(spec, base)
	var engine: Dictionary = GarageStats.preview_next(spec, base, "engine")
	check(float(engine["speed"]) > float(now["speed"]), "engine preview raises top speed")
	check(float(engine["accel"]) > float(now["accel"]), "engine preview raises acceleration")
	var weight: Dictionary = GarageStats.preview_next(spec, base, "weight")
	check(float(weight["accel"]) > float(now["accel"]), "weight preview raises acceleration")
	check(is_equal_approx(float(weight["speed"]), float(now["speed"])), "weight preview leaves top speed alone")


func test_maxed_part_previews_its_current_stats() -> void:
	var spec: CarSpec = load(SPEC_PATH) as CarSpec
	var maxed: Dictionary = {"engine": GameState.MAX_UPGRADE_LEVEL, "tires": 0, "nitro": 0, "weight": 0}
	var now: Dictionary = GarageStats.compute(spec, maxed)
	var prev: Dictionary = GarageStats.preview_next(spec, maxed, "engine")
	for s: String in ["speed", "accel", "handling", "nitro"]:
		check(is_equal_approx(float(prev[s]), float(now[s])), "maxed engine previews the same %s" % s)
	check(maxed["engine"] == GameState.MAX_UPGRADE_LEVEL, "preview does not change the level dictionary")


## Round 3 score: the bars looked alike (every NITRO 3.2 s, the Lumessa's ACCEL shorter than cheaper cars). The bars
## now rank the roster the way the cars really drive: the measured 0-100 time sets acceleration and the nitro bar.
func test_bars_rank_the_roster_by_real_performance() -> void:
	var none: Dictionary = {"engine": 0, "tires": 0, "nitro": 0, "weight": 0}
	var bars: Dictionary = {}
	for id: String in ["noctra_sable", "bosfor_serce", "atmaca_modified", "kestrel_vanta", "bosfor_yildirim"]:
		var spec: CarSpec = load(CarCatalog.spec_path(id)) as CarSpec
		bars[id] = GarageStats.compute(spec, none)
		var t100: float = float(SpecSheet.data()[id]["t100"])
		var shown: float = float(GarageStats.values(spec, none)["accel"])
		check(absf(shown - 100.0 / 3.6 / t100) < 0.01, "%s acceleration number is its measured 0-100 average (%.2f)" % [id, shown])
	for pair: Array in [["kestrel_vanta", "noctra_sable"], ["kestrel_vanta", "bosfor_serce"], ["bosfor_yildirim", "kestrel_vanta"]]:
		check(float(bars[pair[0]]["accel"]) > float(bars[pair[1]]["accel"]), "%s accel bar beats %s" % pair)
		check(float(bars[pair[0]]["nitro"]) > float(bars[pair[1]]["nitro"]), "%s nitro bar beats %s" % pair)
	# The modified Atmaca reaches 100 in 4.77 s versus 4.83 s, but the Sable gains more speed on a full tank.
	check(float(bars["atmaca_modified"]["accel"]) > float(bars["noctra_sable"]["accel"]), "modified Atmaca accelerates faster than Sable")
	check(float(bars["noctra_sable"]["nitro"]) > float(bars["atmaca_modified"]["nitro"]), "Sable nitro beats modified Atmaca")
	check(float(bars["bosfor_yildirim"]["speed"]) - float(bars["bosfor_serce"]["speed"]) > 0.4, "a hypercar's speed bar is far longer than a hatch's")
	for id: String in bars:
		for s: String in ["speed", "accel", "handling", "nitro"]:
			check(float(bars[id][s]) > 0.0 and float(bars[id][s]) < 1.0, "%s stock %s bar leaves room for upgrades" % [id, s])
	# the number beside each bar is the value the bar maps (round 3 review: NITRO showed 3.2 s beside unequal bars)
	var sable: CarSpec = load(CarCatalog.spec_path("noctra_sable")) as CarSpec
	var shown_v: Dictionary = GarageStats.values(sable, none)
	for s: String in GarageStats.RANGE:
		var r: Vector2 = GarageStats.RANGE[s]
		check(is_equal_approx((float(shown_v[s]) - r.x) / (r.y - r.x), float(bars["noctra_sable"][s])), "Sable %s number matches its bar" % s)
	# full is past the best maxed car, so the last upgrade still moves every bar
	var all5: Dictionary = {"engine": 5, "tires": 5, "nitro": 5, "weight": 5}
	for id: String in ["bosfor_yildirim", "kestrel_revenant", "noctra_sable"]:
		var top: Dictionary = GarageStats.compute(load(CarCatalog.spec_path(id)) as CarSpec, all5)
		for s: String in ["speed", "accel", "handling", "nitro"]:
			check(float(top[s]) < 1.0, "%s maxed %s bar is still below full" % [id, s])
	metric("stock_bars", bars)
