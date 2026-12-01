extends "res://tests/test_case.gd"

const K: float = 3.6
const TRACKS: Dictionary = {
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn",
	"city": "res://world/city_01/city_01.tscn",
	"maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn",
	"galata": "res://world/istanbul_galata/istanbul_galata.tscn",
}
# track, s, side, kmh
const CASES: Array = [
	["bogaz", 378.0, 1.0, 200.0],
	["bogaz", 1756.0, 1.0, 200.0],
	["bogaz", 929.0, 1.0, 120.0],
	["city", 374.0, -1.0, 200.0],
	["city", 101.0, 1.0, 120.0],
	["maslak", 384.0, 1.0, 200.0],
	["maslak", 665.0, -1.0, 120.0],
	["galata", 810.0, -1.0, 200.0],
	["galata", 439.0, 1.0, 120.0],
]


func _desc(n: Node) -> String:
	var s := "%s(%s)" % [n.name, n.get_class()]
	var p := n.get_parent()
	if p != null:
		s += " <" + str(p.name)
		if p.get_parent() != null:
			s += " <" + str(p.get_parent().name)
		s += ">"
	if n is CollisionObject3D:
		s += " L%d" % (n as CollisionObject3D).collision_layer
	return s


func test_detail() -> void:
	var loaded: Dictionary = {}
	for cs: Array in CASES:
		var tn: String = cs[0]
		var track: Track = (load(TRACKS[tn]) as PackedScene).instantiate() as Track
		add(track)
		await frames(3)
		var car := ArcadeCar.new()
		car.spec = load("res://vehicles/specs/noctra_sable.tres") as CarSpec
		add(car)
		var s: float = cs[1]
		var side: float = cs[2]
		var sp: float = cs[3]
		var c: Vector3 = track.get_point_at(s)
		var t: Vector3 = track.get_tangent_at(s)
		var yaw0: float = atan2(-t.x, -t.z)
		car.reset_to(Transform3D(Basis(Vector3.UP, yaw0 - side * deg_to_rad(15.0)), c + Vector3(0, 0.47, 0)))
		await frames(5)
		car.linear_velocity = -car.global_transform.basis.z * sp / K
		car.input.throttle = 1.0
		print("PROBE DETAIL == %s s=%.0f side=%.0f v=%.0f start=(%.1f,%.1f,%.1f) width=%.1f span=%s" % [tn, s, side, sp, c.x, c.y, c.z, track.width, str(track.get_road_span(s))])
		var last_desc := ""
		var next_log := 0
		for i in 240:
			await frames(1)
			var cb: Array[Node3D] = car.get_colliding_bodies()
			var d := ""
			for b: Node3D in cb:
				d += _desc(b) + " | "
			var lat: float = track.get_lateral_offset(car.global_position)
			if d != last_desc or (i >= next_log and car.speed_kmh < 60.0):
				print("PROBE DETAIL  t=%.2f v=%.0f lat=%.1f y=%.2f slip=%.0f yaw=%.1f fwd=%.0f up=%.2f contacts=%s" % [float(i) / 60.0, car.speed_kmh, lat, car.global_position.y, car.drift_angle_deg, car.angular_velocity.y, car.forward_speed * K, car.global_transform.basis.y.y, d])
				last_desc = d
				next_log = i + 30
		car.queue_free()
		track.queue_free()
		await frames(3)
