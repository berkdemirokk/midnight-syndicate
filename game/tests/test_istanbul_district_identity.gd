extends "res://tests/test_case.gd"
## Istanbul district identity, data only (no track is built): the seven district scenes are configured differently from
## one another (mood, window life, lamp emphasis) and every material a look names exists, so a district cannot quietly
## drift back to the shared generic night. Also guards the photo-front group variation and the per-district street props.
## Run at --fixed-fps 60.

const SCENES: Dictionary = {
	"taksim": "res://world/istanbul_taksim/istanbul_taksim.tscn",
	"nisantasi": "res://world/istanbul_nisantasi/istanbul_nisantasi.tscn",
	"dolapdere": "res://world/istanbul_dolapdere/istanbul_dolapdere.tscn",
	"yildirim": "res://world/istanbul_yildirim/istanbul_yildirim.tscn",
	"galata": "res://world/istanbul_galata/istanbul_galata.tscn",
	"maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn",
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn",
}
const LAYOUTS: Dictionary = {
	"taksim": "res://assets/world/istanbul_taksim/istanbul_taksim_layout.json",
	"nisantasi": "res://assets/world/istanbul_nisantasi/istanbul_nisantasi_layout.json",
	"dolapdere": "res://assets/world/istanbul_dolapdere/istanbul_dolapdere_layout.json",
	"yildirim": "res://assets/world/istanbul_yildirim/istanbul_yildirim_layout.json",
	"galata": "res://assets/world/istanbul_galata/istanbul_galata_layout.json",
	"maslak": "res://assets/world/istanbul_maslak/istanbul_maslak_layout.json",
	"bogaz": "res://assets/world/istanbul_bogaz/istanbul_bogaz_layout.json",
}


## The scene's track root, not added to the tree: _ready (the build) never runs, only the exported configuration reads.
func _builder(id: String) -> CityBuilder:
	var t: CityBuilder = (load(String(SCENES[id])) as PackedScene).instantiate() as CityBuilder
	return t


func test_every_district_has_its_own_mood() -> void:
	var moods: Dictionary = {}
	var looks: Dictionary = {}
	for id: String in SCENES:
		var t: CityBuilder = _builder(id)
		check(not t.material_looks.is_empty(), "%s: no material_looks, the district falls back to the shared kit look" % id)
		# Every material a look names must exist, or the entry is a silent no-op (and a warning on the GPU).
		for mat: String in t.material_looks:
			check(MaterialLibrary.is_bound(mat), "%s: material_looks names %s, which MaterialLibrary does not know" % [id, mat])
		var mood: String = "%s|%s|%.2f|%.2f" % [t.ambient_color.to_html(false), t.sky_glow_colour.to_html(false), t.glow_intensity, t.moon_energy]
		check(not moods.has(mood), "%s and %s share the same night mood %s" % [id, moods.get(mood, ""), mood])
		moods[mood] = id
		var look_key: String = str(t.material_looks)
		check(not looks.has(look_key), "%s and %s share the same material_looks" % [id, looks.get(look_key, "")])
		looks[look_key] = id
		t.free()
	metric("distinct_moods", moods.size())
	metric("distinct_looks", looks.size())


## Window life is the cheapest district tell there is (no geometry): the lit share must differ between districts, not
## be the same number copied everywhere.
func test_window_life_differs_per_district() -> void:
	var fractions: Dictionary = {}
	for id: String in SCENES:
		var t: CityBuilder = _builder(id)
		var look: Dictionary = t.material_looks.get("M_WindowAtlas", {})
		check(look.has("lit_fraction"), "%s: no M_WindowAtlas lit_fraction" % id)
		var lit: float = float(look.get("lit_fraction", -1.0))
		check_range(lit, 0.3, 0.75, "%s lit fraction" % id)
		fractions[roundi(lit * 100)] = true
		t.free()
	metric("lit_fractions", fractions.size())
	check(fractions.size() >= 5, "only %d distinct window lit fractions over %d districts: they still read alike" % [fractions.size(), SCENES.size()])


## A lamp scale for a district name the layout does not have is dead configuration.
func test_lamp_emphasis_names_real_districts() -> void:
	for id: String in SCENES:
		var t: CityBuilder = _builder(id)
		var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(LAYOUTS[id])))
		var districts: Dictionary = {}
		for v: Variant in layout["lights"]:
			districts[String((v as Dictionary).get("district", ""))] = true
		check(not t.lamp_district_scale.is_empty(), "%s: no lamp district emphasis" % id)
		for d: String in t.lamp_district_scale:
			check(districts.has(d), "%s: lamp_district_scale names %s, no light of the layout is in that district" % [id, d])
		t.free()


## The photo-front groups carry the district's own setback and roofline break (a dense old market against a flush tower
## plaza), and a group without them still gets the shared defaults.
func test_photo_front_groups_vary_by_district() -> void:
	var pairs: Dictionary = {}
	for key: String in ["istanbul_bogaz", "istanbul_galata", "istanbul_maslak"]:
		var set: Dictionary = PhotoFronts.SETS[key]
		var varied: int = 0
		for v: Variant in set["groups"]:
			var g: Dictionary = v
			check(float(g["w"]) > 0.0 and float(g["h"]) > 0.0 and float(g["depth"]) > 0.0, "%s: a group has no house size" % key)
			if g.has("setback") or g.has("height_vary"):
				varied += 1
				pairs["%s|%s" % [g.get("setback", PhotoFronts.SETBACK_MAX_M), g.get("height_vary", PhotoFronts.HEIGHT_VARY)]] = true
		check(varied > 0, "%s: no group sets its own setback or roofline break" % key)
	var plain: Dictionary = (PhotoFronts.SETS["city_01"]["groups"] as Array)[0]
	check(not plain.has("setback") and not plain.has("height_vary"), "city_01 should keep the shared defaults")
	metric("photo_group_variants", pairs.size())
	check(pairs.size() >= 4, "only %d distinct setback/roofline pairs: the photo rows still repeat between districts" % pairs.size())


## Every kerb-side prop of a district flavour must be shipped, or the mix silently loses a prop.
func test_street_flavour_props_are_shipped() -> void:
	for key: String in StreetProps.FLAVOUR:
		var flavour: Dictionary = StreetProps.FLAVOUR[key]
		for p: Variant in flavour.get("kerb", []):
			check(ResourceLoader.exists(StreetProps.DIR + String(p) + ".glb"), "%s: kerb prop %s is not in %s" % [key, String(p), StreetProps.DIR])
