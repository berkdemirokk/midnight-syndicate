extends PavementCrowd
## Bogaz keeps event boards on both sides for 90 m before the finish.
## Allow for the half board and the outer member of a group at each end.
const BOARD_ZONE_M := 90.0
const END_PAD_M := EventDressing.BARRIER_STEP_M * 0.5 + 0.75
const MIN_OFFSET_M := EventDressing.BARRIER_LAT_M + EventDressing.BODY_RADIUS_M + 0.45


static func behind_boards(s: float, finish: float, lap: float) -> bool:
	return fposmod(finish - s + END_PAD_M, lap) <= BOARD_ZONE_M + 2.0 * END_PAD_M


func _spot(track: Track, s: float, side: float) -> void:
	var first := people.size()
	super._spot(track, s, side)
	if not behind_boards(s, track.finish_offset_m, track.length):
		return
	# EventDressing uses the road width, not the irregular kerb. Filter after
	# sampling so the RNG and every other group stay unchanged.
	for i in range(people.size() - 1, first - 1, -1):
		var lateral := absf(track.get_lateral_offset(people[i].pos, s))
		if lateral < track.width * 0.5 + MIN_OFFSET_M:
			people.remove_at(i)
