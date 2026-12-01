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


## The maker's paint for car_id, or fallback for a car without a maker.
static func maker_paint(car_id: String, fallback: Color) -> Color:
	var b: Dictionary = CarBrands.brand(car_id)
	return b["paint"] as Color if b.has("paint") else fallback


## Maker caliper colour on the car's brake calipers (a car node with CarLod children); no-op without a maker.
static func apply_caliper(car: Node, car_id: String) -> void:
	var b: Dictionary = CarBrands.brand(car_id)
	if b.has("caliper"):
		CarMaterials.set_caliper(car, b["caliper"] as Color)
