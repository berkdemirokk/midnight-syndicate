class_name BrandPaint
extends RefCounted
## The maker's own colours as the default look of a car: paint for cars the player has not painted (a saved paint is never
## replaced, GameState.has_chosen_paint) and for rivals, brake calipers for every catalog car.


## The player's saved paint when they picked one, else the maker's paint, else the saved (default) paint.
static func for_car(car_id: String) -> Color:
	var saved: Color = Color.from_string(str(GameState.get_setup(car_id)["paint_color"]), CarMaterials.DEFAULT_PAINT)
	if GameState.has_chosen_paint(car_id):
		return saved
	return maker_paint(car_id, saved)


## The factory paint for car_id (model colour, else the maker's), or fallback for a car without a maker.
static func maker_paint(car_id: String, fallback: Color) -> Color:
	return CarBrands.paint(car_id, fallback)


## Paints for a rival whose own would pass for another car's on the grid: pearl, sapphire, yellow, olive, gunmetal, teal.
const SPARE: Array[Color] = [Color(0.92, 0.92, 0.90), Color(0.10, 0.30, 0.68), Color(0.98, 0.78, 0.10), Color(0.26, 0.44, 0.10), Color(0.17, 0.18, 0.20), Color(0.02, 0.75, 0.71)]
const ALIKE: float = 0.25  ## distance in the paint values below which two cars read as one colour from behind


## paint when no car on the grid wears one like it yet, else the first spare colour that stands apart: the red Kagero
## chased a brick-red Wildfire in its first races and the player lost their own car in the pack.
static func apart(paint: Color, taken: Array[Color]) -> Color:
	var choices: Array[Color] = [paint]
	choices.append_array(SPARE)
	for c: Color in choices:
		if taken.all(func(t: Color) -> bool: return Vector3(c.r - t.r, c.g - t.g, c.b - t.b).length() >= ALIKE):
			return c
	return paint


## Maker caliper colour on the car's brake calipers (a car node with CarLod children); no-op without a maker.
static func apply_caliper(car: Node, car_id: String) -> void:
	var b: Dictionary = CarBrands.brand(car_id)
	if b.has("caliper"):
		CarMaterials.set_caliper(car, b["caliper"] as Color)
