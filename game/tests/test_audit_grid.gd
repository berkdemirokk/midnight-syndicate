extends "res://tests/test_case.gd"
const FREE = preload("res://core/free_race.gd")

func _models(cfg: RaceConfig, car: String) -> Array[String]:
	cfg.car_scene = CarCatalog.scene_path(car)
	var rivals := RaceScene.grid_models(cfg, cfg.opponent_count)
	check(rivals == RaceScene.grid_models(cfg, cfg.opponent_count), "preload and spawn differ")
	var ids: Array[String] = [car]
	var colors: Array[Color] = [Color.WHITE]
	for r: Dictionary in rivals:
		var id: String = r["id"]
		check(id in CarCatalog.available_ids() and id != car and id != ids.back(), "invalid rival " + id)
		check(r["scene"] == CarCatalog.scene_path(id), "body mismatch")
		var paint := BrandPaint.apart(BrandPaint.maker_paint(id, cfg.opponent_paint(ids.size()-1)), colors)
		if id in ids:
			check(colors[ids.find(id)] != paint, "identical pair")
			check(cfg.boss_rival_key.is_empty() or id != ids[1], "duplicated leader")
		colors.append(paint)
		ids.append(id)
	check(ids.size() == cfg.opponent_count + 1 and _unique(ids) == mini(CarCatalog.available_ids().size(), ids.size()), "avoidable repeats " + str(ids))
	return ids

func _unique(ids: Array[String]) -> int:
	var unique: Dictionary = {}
	for id: String in ids:
		unique[id] = true
	return unique.size()

func test_lineup() -> void:
	var totals := [0,0,0,0,0,0,0]
	var examples: Array = []
	for e: int in EventCatalog.count():
		var event := EventCatalog.id_at(e)
		var cfg := EventCatalog.config_for(event)
		if cfg == null or not cfg.rival_mix or cfg.opponent_count < 1:
			continue
		var bad: int = 0
		totals[0] += 1
		if cfg.opponent_count >= 5:
			totals[1] += 1
		for id: String in CarCatalog.available_ids():
			var ids := _models(cfg,id)
			print("FIELD ",JSON.stringify([event,id,ids]))
			totals[2] += 1
			if _unique(ids) < ids.size():
				bad += 1
				totals[3] += 1
				if ids.size() <= 5:
					totals[4] += 1
				if id == CarCatalog.STARTER:
					totals[5] += 1
			if id == CarCatalog.STARTER and (examples.size() < 6 or event in ["galata_sprint","pursuit_wharf_survive","istanbul_championship"]):
				examples.append([event, ids])
		if bad == CarCatalog.available_ids().size():
			totals[6] += 1
	print("AUDIT totals events,6+car,config,duplicate,avoidable,starter,always_bad ",totals," catalog ",EventCatalog.count())
	print("AUDIT examples ",JSON.stringify(examples))
	var old: bool = FREE.open_all
	FREE.open_all = true
	check(totals[0] == 59 and totals[2] == 708 and totals[3] == 0, "event coverage and unique grids for twelve cars")
	for count: int in range(1,6):
		var total := 0
		var duplicate := 0
		for course: String in FREE.available_tracks(GameState):
			var cfg: RaceConfig = FREE.build(GameState,course,"day",false,count)
			for id: String in CarCatalog.available_ids():
				var ids := _models(cfg,id)
				print("FREEFIELD ",JSON.stringify([course,id,ids]))
				total += 1
				if _unique(ids) < ids.size():
					duplicate += 1
		check(total == 84 and duplicate == 0, "free coverage and unique grids for twelve cars")
		print("AUDIT free rivals, duplicate, total ",[count,duplicate,total])
	FREE.open_all = old
