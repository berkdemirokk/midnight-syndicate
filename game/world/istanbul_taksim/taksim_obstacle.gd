extends Node3D
## A fixed point of an obstacle on the road, for AIDriver (group AIDriver.STATIC_OBSTACLE_GROUP): the duck-typed
## fields of a traffic car, standing still. The Taksim tram puts one every few metres along its length.

var placed: bool = true
var speed: float = 0.0
var dir: int = 1
## Track offset along the race direction. The tram sets it on the forward line when the track is built, before
## RaceScene reverses the route; a reversed line runs s -> length - s (Track._flip_line), so the getter flips it.
## Until 2026-12-11 it stayed forward: in taksim_reverse the AI looked for the tram at the wrong offset and drove into it
## (career bot: every car stuck nose-on at the tram body, then reset).
var s: float:
	get:
		var t: Track = _track()
		return fposmod(-_s_forward, t.length) if t != null and t.is_reversed() else _s_forward
	set(v):
		_s_forward = v
var _s_forward: float = 0.0


func _track() -> Track:
	var n: Node = get_parent()
	while n != null and not (n is Track):
		n = n.get_parent()
	return n as Track
