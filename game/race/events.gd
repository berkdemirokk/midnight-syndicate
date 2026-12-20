class_name EventCatalog
extends RefCounted
## Career ladder: six events on City 01 "Neon Wharf Loop", then four World Tour events in Istanbul (Maslak, Bogaz); each an id, text keys, a RaceConfig recipe, a reward
## multiplier and the star rule. Position events: 1st = 3 stars, podium = 2, finish = 1 (GameState.REWARD_STARS).
## Time events carry star_times = [3 stars, 2 stars, 1 star] in seconds; any finish earns at least 1 star, so a slow
## first try still opens the next event.
## Unknown ids (the dev circuit, tests) fall back to position stars and a 1.0 reward multiplier.
## Drift events ("mode": "drift") run a timed solo session and earn stars from the drift score ("star_scores", 3/2/1 stars).
## Elimination events ("mode": "elimination") run cars - 1 laps; the last car out ends every lap, and the player's
## elimination ends the race with a placed result.
## Chapters ("chapter" 1-4) are contiguous runs of the ladder order; "boss" marks the race that closes one.
## "reverse": true runs the track the other way (Track.set_reversed); the event keeps its id, order and rewards.
## Tuning note: the autopilot laps the loop in about 64 s (TEST_RESULTS), so the star times below are a first guess for
## a good human lap and want a play test.

const PODIUM_PLACES: int = 3
const TRACK_MASLAK: String = "res://world/istanbul_maslak/istanbul_maslak.tscn"
const TRACK_BOGAZ: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
const TRACK_GALATA: String = "res://world/istanbul_galata/istanbul_galata.tscn"
const TRACK_YILDIRIM: String = "res://world/istanbul_yildirim/istanbul_yildirim.tscn"
const TRACK_DOLAPDERE: String = "res://world/istanbul_dolapdere/istanbul_dolapdere.tscn"
const TRACK_TAKSIM: String = "res://world/istanbul_taksim/istanbul_taksim.tscn"
const TRACK_NISANTASI: String = "res://world/istanbul_nisantasi/istanbul_nisantasi.tscn"

const EVENTS: Array[Dictionary] = [
	# Showcase and first race: the Ortakoy coast at night, open from the first start ("open": true). One lap of about a
	# Feel pass 2026-12-08 (owner): most events race by day or at sunset, night is kept where the event is about the night.
	# minute against street and muscle cars ("cls" is a comma list): a 352 km/h hypercar never starts on a first-hour grid.
	# Every ladder event has a "cls" pool (chapters 1-4). Boss races name their rival ("boss_rival", an i18n key).
	# ortakoy_night skills 2026-12-14: were 0.78/0.76/0.74, the starter won by 20 s with no input at all. One strong rival:
	# with 0.86/0.83/0.80 a newcomer's pace came in last (test_first_race wants a podium place, second at worst).
	# 2026-12-15: five rivals. The four at 0.71 to 0.68 stay just under the newcomer's 0.72 pace and above the car nobody steers;
	# a player who leads is chased at AIDriver.chase_speed whatever the skill says.
	{"id": "ortakoy_night", "tod": "sunset", "laps": 1, "skills": [0.90, 0.66, 0.65, 0.64, 0.63], "rubber": 0.18, "rubber_gap": 22.0, "leader_ease": 0.05, "hunt": 0.04, "pack_end": 22.0, "chase_speed": 0.98, "defence_shift": 1.8, "level": 1, "mult": 1.5, "track": TRACK_BOGAZ, "place": "ortakoy", "open": true, "cls": "street,muscle", "chapter": 1},
	# Four eligible models leave three distinct opponents after excluding the player.
	# 2026-12-14: wharf_sprint (now Galata) and midnight_time_trial (now Yildirim, yildirim_isinma's star times, were 76/86/104; 2026-12-15 both +3 s for the starter's softer pace, directive #055) left TRACK_BOGAZ:
	# the first seven ladder races all ran on the same street.
	# 2026-12-15: neon_strip_circuit runs on Taksim, harbour_run in Nisantasi and wharf_return in Galata, for the same reason.
	{"id": "wharf_sprint", "track": TRACK_GALATA, "place": "galata", "tod": "day", "laps": 1, "skills": [0.78, 0.75, 0.72], "rubber": 0.10, "rubber_gap": 30.0, "leader_ease": 0.05, "hunt": 0.1, "pack_end": 22.0, "chase_speed": 0.98, "defence_shift": 1.8, "level": 1, "mult": 1.0, "traffic": true, "cls": "street,muscle,gt,super", "chapter": 1},
	{"id": "neon_strip_circuit", "track": TRACK_TAKSIM, "place": "taksim", "cls": "street,muscle", "tod": "night", "laps": 2, "skills": [0.82, 0.80, 0.78, 0.75, 0.72], "rubber": 0.10, "rubber_gap": 30.0, "leader_ease": 0.05, "hunt": 0.1, "pack_end": 22.0, "chase_speed": 0.98, "defence_shift": 1.8, "level": 2, "mult": 1.3, "chapter": 1},
	{"id": "midnight_time_trial", "track": TRACK_YILDIRIM, "place": "yildirim", "tod": "night", "laps": 1, "skills": [], "level": 2, "mult": 1.2, "star_times": [53.0, 65.0, 81.0], "chapter": 1},
	{"id": "overpass_duel", "track": TRACK_BOGAZ, "place": "ortakoy", "boss_rival": "rival.boss.overpass", "cls": "street,muscle", "tod": "day", "laps": 2, "skills": [0.96], "lead_ease": 0.4, "level": 3, "mult": 1.6, "reverse": true, "chapter": 1, "boss": true},
	{"id": "harbour_run", "track": TRACK_NISANTASI, "place": "nisantasi", "cls": "muscle,gt", "tod": "sunset", "laps": 2, "skills": [0.94, 0.93, 0.92, 0.91, 0.90], "level": 3, "mult": 2.0, "chapter": 2},
	{"id": "syndicate_final", "track": TRACK_BOGAZ, "place": "ortakoy", "cls": "muscle,gt", "tod": "day", "laps": 3, "skills": [0.97, 0.96, 0.95, 0.94, 0.93], "level": 4, "mult": 3.0, "chapter": 2},
	# World Tour: Istanbul (unlocked after the Ortakoy final)
	{"id": "maslak_sprint", "cls": "muscle,gt", "tod": "day", "laps": 1, "skills": [0.92, 0.90, 0.88], "level": 3, "mult": 3.2, "track": TRACK_MASLAK, "place": "maslak", "chapter": 2},
	{"id": "bogaz_circuit", "cls": "muscle,gt", "tod": "sunset", "laps": 2, "skills": [0.94, 0.93, 0.92, 0.91, 0.90], "level": 3, "mult": 3.5, "track": TRACK_BOGAZ, "place": "bogaz", "reverse": true, "chapter": 2},
	{"id": "maslak_night", "cls": "muscle,gt", "tod": "night", "laps": 2, "skills": [0.97, 0.96, 0.95, 0.94, 0.93], "level": 4, "mult": 4.0, "track": TRACK_MASLAK, "place": "maslak", "chapter": 2},
	{"id": "bogaz_final", "cls": "muscle,gt", "tod": "sunset", "laps": 3, "skills": [0.96, 0.955, 0.95, 0.945, 0.94], "level": 4, "mult": 5.0, "track": TRACK_BOGAZ, "place": "bogaz", "chapter": 2},
	# Extended tour: existing event ids and order remain unchanged.
	{"id": "maslak_time_trial", "tod": "day", "laps": 1, "skills": [], "level": 2, "mult": 2, "place": "maslak", "star_times": [53.0, 64.0, 80.0], "track": TRACK_MASLAK, "chapter": 2},
	{"id": "bogaz_duel", "boss_rival": "rival.boss.bogaz", "cls": "muscle,gt", "tod": "day", "laps": 1, "skills": [0.93], "level": 3, "mult": 2.5, "place": "bogaz", "track": TRACK_BOGAZ, "reverse": true, "chapter": 2, "boss": true},
	{"id": "wharf_return", "track": TRACK_GALATA, "place": "galata", "cls": "gt,super", "tod": "day", "laps": 2, "skills": [0.91, 0.9, 0.88], "level": 3, "mult": 2.5, "chapter": 3},
	{"id": "maslak_rush", "cls": "gt,super", "tod": "sunset", "laps": 2, "skills": [0.93, 0.92, 0.91], "level": 3, "mult": 3, "place": "maslak", "traffic": true, "track": TRACK_MASLAK, "reverse": true, "chapter": 3},
	{"id": "bogaz_time_trial", "tod": "sunset", "laps": 1, "skills": [], "level": 3, "mult": 3, "place": "bogaz", "star_times": [44.0, 60.0, 75.0], "track": TRACK_BOGAZ, "chapter": 3},
	{"id": "wharf_duel", "track": TRACK_BOGAZ, "place": "ortakoy", "cls": "gt,super", "tod": "night", "weather": "dry", "laps": 2, "skills": [0.96], "level": 3, "mult": 3.2, "reverse": true, "chapter": 3},
	{"id": "maslak_endurance", "cls": "gt,super", "tod": "day", "laps": 3, "skills": [0.94, 0.93, 0.92, 0.91, 0.9], "level": 3, "mult": 3.5, "place": "maslak", "track": TRACK_MASLAK, "chapter": 3},
	{"id": "bogaz_rush", "cls": "gt,super", "tod": "day", "laps": 2, "skills": [0.94, 0.92, 0.9], "level": 3, "mult": 3.5, "place": "bogaz", "traffic": true, "track": TRACK_BOGAZ, "chapter": 3},
	{"id": "wharf_time_trial", "track": TRACK_BOGAZ, "place": "ortakoy", "tod": "sunset", "laps": 1, "skills": [], "level": 3, "mult": 3.5, "star_times": [44.0, 58.0, 72.0], "chapter": 3},
	{"id": "maslak_duel", "boss_rival": "rival.boss.maslak", "cls": "gt,super", "tod": "night", "laps": 2, "skills": [0.92], "level": 4, "mult": 4, "place": "maslak", "track": TRACK_MASLAK, "reverse": true, "chapter": 3, "boss": true},
	{"id": "bogaz_blue_hour", "cls": "gt,super,hyper", "tod": "sunset", "weather": "wet", "laps": 3, "skills": [0.95, 0.94, 0.93, 0.92, 0.91], "level": 4, "mult": 4, "place": "bogaz", "track": TRACK_BOGAZ, "chapter": 4},
	{"id": "wharf_endurance", "track": TRACK_BOGAZ, "place": "ortakoy", "cls": "gt,super,hyper", "tod": "night", "laps": 3, "skills": [0.96, 0.95, 0.94, 0.93, 0.92], "level": 4, "mult": 4.2, "reverse": true, "chapter": 4},
	{"id": "maslak_elite", "cls": "gt,super,hyper", "tod": "sunset", "laps": 2, "skills": [0.98, 0.97, 0.96, 0.95, 0.94], "level": 4, "mult": 4.3, "place": "maslak", "track": TRACK_MASLAK, "reverse": true, "chapter": 4},
	{"id": "bogaz_night_duel", "cls": "gt,super,hyper", "tod": "night", "laps": 2, "skills": [0.94], "level": 4, "mult": 4.5, "place": "bogaz", "track": TRACK_BOGAZ, "reverse": true, "chapter": 4},
	{"id": "wharf_elite", "track": TRACK_BOGAZ, "place": "ortakoy", "cls": "gt,super,hyper", "tod": "day", "laps": 2, "skills": [0.98, 0.97, 0.96, 0.95, 0.94], "level": 4, "mult": 4.5, "chapter": 4},
	{"id": "maslak_master", "cls": "gt,super,hyper", "tod": "night", "laps": 3, "skills": [0.97, 0.96, 0.95, 0.94, 0.93], "level": 4, "mult": 4.7, "place": "maslak", "track": TRACK_MASLAK, "chapter": 4},
	{"id": "bogaz_master", "cls": "gt,super,hyper", "tod": "day", "laps": 3, "skills": [0.97, 0.96, 0.95, 0.94, 0.93], "level": 4, "mult": 4.8, "place": "bogaz", "track": TRACK_BOGAZ, "chapter": 4},
	{"id": "wharf_championship", "track": TRACK_BOGAZ, "place": "ortakoy", "cls": "gt,super,hyper", "tod": "sunset", "laps": 3, "skills": [0.96, 0.955, 0.95, 0.945, 0.94], "level": 4, "mult": 5, "chapter": 4},
	{"id": "istanbul_championship", "boss_rival": "rival.boss.istanbul", "cls": "gt,super,hyper", "tod": "night", "laps": 3, "skills": [0.93, 0.95, 0.945, 0.94, 0.935], "level": 4, "mult": 5.5, "place": "bogaz", "track": TRACK_BOGAZ, "chapter": 4, "boss": true},
	# Modes, appended after the championship so existing saves keep every unlock (the ladder unlocks in order).
	# Provisional tuning: score thresholds and time limits want a human playtest.
	{"id": "drift_harbour", "track": TRACK_BOGAZ, "place": "ortakoy", "unlock_after": "overpass_duel", "mode": "drift", "tod": "sunset", "laps": 1, "skills": [], "level": 2, "mult": 2.0, "time_limit": 60.0, "star_scores": [1000, 600, 250]},
	{"id": "elim_wharf", "track": TRACK_BOGAZ, "place": "ortakoy", "unlock_after": "bogaz_duel", "mode": "elimination", "tod": "day", "laps": 3, "skills": [0.90, 0.88, 0.86], "level": 2, "mult": 2.5, "cls": "street,muscle"},
	{"id": "drift_bogaz", "mode": "drift", "tod": "sunset", "laps": 1, "skills": [], "level": 3, "mult": 3.5, "place": "bogaz", "track": TRACK_BOGAZ, "time_limit": 75.0, "star_scores": [1400, 800, 350]},
	{"id": "elim_maslak", "mode": "elimination", "tod": "sunset", "laps": 4, "skills": [0.95, 0.94, 0.93, 0.92], "level": 3, "mult": 4.0, "place": "maslak", "track": TRACK_MASLAK},
	# Career pursuit events, right after the last mode event so the ladder gates them in turn (an open row in front of
	# them would unlock the first one at once). A survive run has laps x 60 s > survive_s: the race must not end first.
	{"id": "pursuit_harbour_chase", "track": TRACK_BOGAZ, "place": "ortakoy", "tod": "night", "laps": 3, "skills": [0.96, 0.95, 0.94], "level": 3, "mult": 2.5, "survive_s": 120.0, "traffic": true, "cls": "street,muscle", "pursuit": true},
	{"id": "pursuit_maslak_hunt", "tod": "night", "laps": 2, "skills": [0.97, 0.96, 0.95], "level": 4, "mult": 2.75, "place": "maslak", "track": TRACK_MASLAK, "pursuit": true},
	{"id": "pursuit_bogaz_gauntlet", "tod": "sunset", "laps": 4, "skills": [0.98, 0.97, 0.96], "level": 4, "mult": 3.25, "survive_s": 180.0, "place": "bogaz", "track": TRACK_BOGAZ, "pursuit": true},
	# Police chase on the Bosphorus at night: "open" (never locked, never gates the ladder), "pursuit" opts in to PursuitMode.
	{"id": "bogaz_escape", "tod": "night", "laps": 2, "skills": [0.9, 0.88, 0.86], "level": 3, "mult": 3.0, "place": "bogaz", "track": TRACK_BOGAZ, "open": true, "pursuit": true, "cls": "street,muscle"},
	# Pursuit runs, open: independent of the career ladder, on all three tracks. "survive_s" = the survive goal (chase time, no bust).
	{"id": "pursuit_wharf_escape", "track": TRACK_BOGAZ, "place": "ortakoy", "tod": "day", "laps": 2, "skills": [0.9, 0.88, 0.86], "level": 2, "mult": 1.5, "traffic": true, "cls": "street,muscle", "open": true, "pursuit": true},
	{"id": "pursuit_wharf_survive", "track": TRACK_BOGAZ, "place": "ortakoy", "tod": "sunset", "laps": 3, "skills": [0.92, 0.9, 0.88], "level": 2, "mult": 1.75, "survive_s": 150.0, "traffic": true, "cls": "street,muscle", "open": true, "pursuit": true},
	{"id": "pursuit_maslak_escape", "tod": "day", "laps": 2, "skills": [0.92, 0.9, 0.88], "level": 3, "mult": 1.75, "place": "maslak", "track": TRACK_MASLAK, "open": true, "pursuit": true},
	{"id": "pursuit_maslak_survive", "tod": "sunset", "laps": 3, "skills": [0.94, 0.92, 0.9], "level": 3, "mult": 2.0, "survive_s": 150.0, "place": "maslak", "track": TRACK_MASLAK, "open": true, "pursuit": true},
	{"id": "pursuit_bogaz_survive", "tod": "night", "laps": 3, "skills": [0.94, 0.93, 0.92], "level": 3, "mult": 2.0, "survive_s": 150.0, "place": "bogaz", "track": TRACK_BOGAZ, "open": true, "pursuit": true},
	{"id": "classic_cup", "track": TRACK_BOGAZ, "place": "ortakoy", "tod": "day", "laps": 2, "skills": [0.84, 0.82, 0.80, 0.78], "level": 2, "mult": 1.5, "cls": "street,muscle,gt", "open": true},
	{"id": "hatch_cup", "track": TRACK_BOGAZ, "place": "ortakoy", "tod": "sunset", "laps": 2, "skills": [0.84, 0.82, 0.80, 0.78], "level": 2, "mult": 1.5, "cls": "gt,super,hyper", "open": true},
	# Karakoy - Galata (1.5 km: quay, tram street, tower square, cobbled bends). Open: outside the ladder, appended so
	# old saves keep every unlock. The sprint runs ambient traffic and keeps the street pool.
	{"id": "galata_sprint", "tod": "day", "laps": 1, "skills": [0.86, 0.84, 0.82], "level": 2, "mult": 1.5, "traffic": true, "cls": "street,muscle", "place": "galata", "track": TRACK_GALATA, "open": true},
	{"id": "galata_circuit", "tod": "sunset", "laps": 3, "skills": [0.90, 0.88, 0.87, 0.85], "level": 2, "mult": 2.0, "cls": "street,muscle", "place": "galata", "track": TRACK_GALATA, "open": true},
	{"id": "galata_night", "tod": "night", "laps": 2, "skills": [0.92, 0.90, 0.88, 0.86], "level": 3, "mult": 2.2, "cls": "muscle,gt", "place": "galata", "track": TRACK_GALATA, "open": true},
	# Boss race of the Galata side district (DistrictCatalog 5): not open, appended last. It asks for the district's
	# reputation and a podium in the three Galata races above (GameState.is_event_unlocked), not for the ladder.
	# "chapter": 5 holds this one race: the career screen shows it as the side district's final.
	{"id": "galata_duel", "boss_rival": "rival.boss.galata", "cls": "gt,super", "tod": "sunset", "laps": 2, "skills": [0.94], "level": 4, "mult": 4.2, "place": "galata", "track": TRACK_GALATA, "chapter": 5, "boss": true},
	# Bayrampasa - Yildirim Mahallesi (1.6 km apartment-street loop, expansion lane C). Starter event of the district: open, appended
	# last (outside the ladder and with no chapter, so nothing before it moves and old saves keep every unlock). Three weak rivals and
	# ambient traffic: one lane with the race direction (TrafficSystem narrow-road mode), so the 9.5 m street keeps moving.
	{"id": "yildirim_simit", "tod": "day", "laps": 3, "skills": [0.78, 0.76, 0.74], "level": 1, "mult": 1.2, "traffic": true, "cls": "street,muscle", "place": "yildirim", "track": TRACK_YILDIRIM, "open": true},
	# Side-district rewards (Yildirim, Dolapdere, Taksim, Nisantasi) are kept small on purpose: all events together must keep
	# test_economy in its 1.5-2.0 band (cost of every car and upgrade over a three-star career); the four districts share about
	# 30 multiplier points. A richer side career needs an owner economy decision (car prices or the reward table).
	# Yildirim side district (DistrictCatalog 6, the starting region): four more open races, appended after the starter in
	# the design order (warm-up time trial, Cumba sprint, minibus traffic race, school-gate drift), then the boss. Open rows
	# neither gate the ladder nor move an unlock, so old saves keep every unlock. star_times are from the autopilot lap
	# (test_istanbul_yildirim race times, about 60 s a lap) and want a play test.
	{"id": "yildirim_isinma", "tod": "sunset", "laps": 1, "skills": [], "level": 1, "mult": 1.0, "star_times": [53.0, 65.0, 81.0], "place": "yildirim", "track": TRACK_YILDIRIM, "open": true},
	{"id": "yildirim_cumba_sprint", "tod": "night", "laps": 1, "skills": [0.80, 0.78, 0.76], "level": 1, "mult": 1.0, "cls": "street,muscle", "place": "yildirim", "track": TRACK_YILDIRIM, "open": true},
	{"id": "yildirim_dolmus", "tod": "day", "laps": 2, "skills": [0.82, 0.80, 0.78, 0.76], "level": 1, "mult": 1.1, "traffic": true, "cls": "street,muscle", "place": "yildirim", "track": TRACK_YILDIRIM, "open": true},
	{"id": "yildirim_okul_drift", "mode": "drift", "tod": "sunset", "laps": 1, "skills": [], "level": 1, "mult": 1.0, "time_limit": 60.0, "star_scores": [900, 550, 220], "place": "yildirim", "track": TRACK_YILDIRIM, "open": true},
	# Boss of the Yildirim district: not open, asks for the district reputation and a podium in its four qualifiers. "chapter": 6.
	{"id": "yildirim_duel", "boss_rival": "rival.boss.yildirim", "cls": "street,muscle", "tod": "night", "laps": 2, "skills": [0.90], "level": 2, "mult": 1.5, "place": "yildirim", "track": TRACK_YILDIRIM, "chapter": 6, "boss": true},
	# Dolapdere side district (DistrictCatalog 7): the hill loop (2.56 km, 47 m climb, R 9 m hairpin). The district opens once the
	# Yildirim duel has been raced ("unlock_after"), so the Istanbul order Yildirim -> Dolapdere holds without touching the ladder:
	# appended, gated by their own row, old saves keep every unlock. Five race types: sprint with traffic, hill-climb time trial,
	# hairpin drift, the loop run in reverse (the descent becomes the climb), the day circuit, then the boss duel (chapter 7).
	# Hill-climb stars: the best AI laps the loop in about 77 s (test_istanbul_dolapdere, 2 laps in 153.8 s); 3 stars at 1.2x
	# that, as midnight_time_trial does against the 64 s City 01 autopilot lap. Want a play test.
	{"id": "dolapdere_sprint", "unlock_after": "yildirim_duel", "tod": "day", "laps": 1, "skills": [0.88, 0.86, 0.84], "level": 2, "mult": 1.0, "traffic": true, "cls": "street,muscle", "place": "dolapdere", "track": TRACK_DOLAPDERE},
	{"id": "dolapdere_hill_tt", "unlock_after": "yildirim_duel", "tod": "sunset", "laps": 1, "skills": [], "level": 2, "mult": 1.0, "star_times": [74.0, 90.0, 112.0], "place": "dolapdere", "track": TRACK_DOLAPDERE},
	{"id": "dolapdere_drift", "unlock_after": "yildirim_duel", "mode": "drift", "tod": "night", "laps": 1, "skills": [], "level": 2, "mult": 1.1, "time_limit": 75.0, "star_scores": [1200, 700, 300], "place": "dolapdere", "track": TRACK_DOLAPDERE},
	{"id": "dolapdere_reverse", "unlock_after": "yildirim_duel", "tod": "sunset", "laps": 2, "skills": [0.90, 0.88, 0.86, 0.84], "level": 3, "mult": 1.1, "reverse": true, "cls": "muscle,gt", "place": "dolapdere", "track": TRACK_DOLAPDERE},
	{"id": "dolapdere_circuit", "unlock_after": "yildirim_duel", "tod": "day", "laps": 2, "skills": [0.92, 0.90, 0.88, 0.86, 0.84], "level": 3, "mult": 1.2, "cls": "muscle,gt", "place": "dolapdere", "track": TRACK_DOLAPDERE},
	{"id": "dolapdere_duel", "unlock_after": "yildirim_duel", "boss_rival": "rival.boss.dolapdere", "cls": "muscle,gt", "tod": "sunset", "laps": 2, "skills": [0.93], "level": 3, "mult": 1.6, "place": "dolapdere", "track": TRACK_DOLAPDERE, "chapter": 7, "boss": true},
	# Taksim side district (DistrictCatalog 8): the Ridge Loop (2.05 km fictional closed route: Cumhuriyet avenue, Harbiye
	# sweeper, hotel street chicane, two tight corners across the square apron). Opens once the Dolapdere duel has been raced
	# (Istanbul order Yildirim -> Dolapdere -> Taksim). Six race types: avenue sprint with traffic, time attack, apron drift,
	# night circuit, reverse run, boss duel (chapter 8). No crowds or civic context on the square (design rule).
	{"id": "taksim_sprint", "unlock_after": "dolapdere_duel", "tod": "day", "laps": 1, "skills": [0.90, 0.88, 0.86], "level": 3, "mult": 1.1, "traffic": true, "cls": "muscle,gt", "place": "taksim", "track": TRACK_TAKSIM},
	{"id": "taksim_time_attack", "unlock_after": "dolapdere_duel", "tod": "sunset", "laps": 1, "skills": [], "level": 3, "mult": 1.1, "star_times": [63.0, 76.0, 95.0], "place": "taksim", "track": TRACK_TAKSIM},
	{"id": "taksim_drift", "unlock_after": "dolapdere_duel", "mode": "drift", "tod": "night", "laps": 1, "skills": [], "level": 3, "mult": 1.2, "time_limit": 60.0, "star_scores": [1100, 650, 280], "place": "taksim", "track": TRACK_TAKSIM},
	{"id": "taksim_circuit", "unlock_after": "dolapdere_duel", "tod": "night", "laps": 3, "skills": [0.93, 0.92, 0.91, 0.90, 0.89], "level": 3, "mult": 1.3, "cls": "muscle,gt", "place": "taksim", "track": TRACK_TAKSIM},
	{"id": "taksim_reverse", "unlock_after": "dolapdere_duel", "tod": "sunset", "laps": 2, "skills": [0.93, 0.91, 0.89, 0.87], "level": 3, "mult": 1.3, "reverse": true, "cls": "muscle,gt", "place": "taksim", "track": TRACK_TAKSIM},
	{"id": "taksim_duel", "unlock_after": "dolapdere_duel", "boss_rival": "rival.boss.taksim", "cls": "gt,super", "tod": "sunset", "laps": 2, "skills": [0.94], "level": 4, "mult": 1.8, "place": "taksim", "track": TRACK_TAKSIM, "chapter": 8, "boss": true},
	# Nisantasi side district (DistrictCatalog 9), the prestige district: the Prestige Loop (1.22 km fictional closed route:
	# Tesvikiye, the Valikonagi double-left hairpin, the Abdi Ipekci sweeper, Bronz Sokagi past the gallery corner). Opens once
	# the Taksim duel has been raced; elite classes only (gt, super, hyper). Three-lap prestige time attack, gallery sprint,
	# wet night concours hot lap (super class), reverse run, elite invitation, boss duel (chapter 9). Star times from the best AI
	# lap (about 48 s, test_istanbul_nisantasi) at about 1.2x, as the other time trials; want a play test.
	{"id": "nisantasi_time_attack", "unlock_after": "taksim_duel", "tod": "day", "laps": 3, "skills": [], "level": 4, "mult": 1.3, "star_times": [122.0, 155.0, 195.0], "place": "nisantasi", "track": TRACK_NISANTASI},
	{"id": "nisantasi_sprint", "unlock_after": "taksim_duel", "tod": "sunset", "laps": 1, "skills": [0.94, 0.93, 0.92], "level": 4, "mult": 1.3, "cls": "gt,super", "place": "nisantasi", "track": TRACK_NISANTASI},
	{"id": "nisantasi_concours", "unlock_after": "taksim_duel", "tod": "night", "weather": "wet", "laps": 1, "skills": [], "level": 4, "mult": 1.4, "star_times": [45.0, 56.0, 70.0], "cls": "super,hyper", "place": "nisantasi", "track": TRACK_NISANTASI},
	{"id": "nisantasi_reverse", "unlock_after": "taksim_duel", "tod": "sunset", "laps": 2, "skills": [0.95, 0.94, 0.93, 0.92], "level": 4, "mult": 1.4, "reverse": true, "cls": "gt,super", "place": "nisantasi", "track": TRACK_NISANTASI},
	{"id": "nisantasi_elite", "unlock_after": "taksim_duel", "tod": "night", "laps": 3, "skills": [0.97, 0.96, 0.95, 0.94, 0.93], "level": 4, "mult": 1.5, "cls": "super,hyper", "place": "nisantasi", "track": TRACK_NISANTASI},
	{"id": "nisantasi_duel", "unlock_after": "taksim_duel", "boss_rival": "rival.boss.nisantasi", "cls": "super,hyper", "tod": "sunset", "laps": 2, "skills": [0.95], "level": 4, "mult": 1.9, "place": "nisantasi", "track": TRACK_NISANTASI, "chapter": 9, "boss": true},
]


## Goal checks at the finish look up each career record several times.
static var _indices: Dictionary[String, int] = _build_indices()


## Race mode of an event: RaceConfig.MODE_RACE unless the event names another one.
static func mode_of(id: String) -> String:
	return str(find(id).get("mode", RaceConfig.MODE_RACE))


## True for drift events: stars come from the drift score, not from the finishing position.
static func is_score_event(id: String) -> bool:
	return find(id).has("star_scores")


## True for showcase events that never lock and never gate the ladder.
static func is_open(id: String) -> bool:
	return bool(find(id).get("open", false))


## True for the police-chase runs (pursuit mode); Quick race leaves them out.
static func is_pursuit(id: String) -> bool:
	return bool(find(id).get("pursuit", false))


## The event whose win or star unlocks id out of ladder order ("unlock_after"), or "" for the ladder rule.
static func unlock_gate(id: String) -> String:
	return str(find(id).get("unlock_after", ""))


static func count() -> int:
	return EVENTS.size()


static func _build_indices() -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for i: int in EVENTS.size():
		result[EVENTS[i]["id"]] = i
	return result


static func index_of(id: String) -> int:
	return _indices.get(id, -1)


## The event dictionary for id, or an empty one. Ids outside this ladder are looked up in the city packs
## (CityCatalog.city_event): their events share this schema, so configs, stars and rewards work unchanged.
static func find(id: String) -> Dictionary:
	var i: int = index_of(id)
	return EVENTS[i] if i >= 0 else CityCatalog.city_event(id)


static func id_at(index: int) -> String:
	return str(EVENTS[index]["id"])


## Id of the event before id, or "" for the first event and unknown ids.
static func previous_id(id: String) -> String:
	var i: int = index_of(id)
	return id_at(i - 1) if i > 0 else ""


## Id of the event after id, or "" for the last event and unknown ids.
static func next_id(id: String) -> String:
	var i: int = index_of(id)
	if i < 0:
		return ""
	for j: int in range(i + 1, EVENTS.size()):  # showcase events are skipped: the ladder ends at its last event
		if not is_open(id_at(j)):
			return id_at(j)
	return ""


## Text key prefix, e.g. "event.wharf_sprint" (+ ".name").
static func name_key(id: String) -> String:
	if find(id).get("reverse", false):  # reverse variants carry their own "Ters yon" / "Reverse" names
		return "event.%s.reverse.name" % id
	return "event.%s.name" % id


## Career chapter of an event (1-4), 0 for the tail (modes and pursuit runs, unchained to a chapter).
static func chapter_of(id: String) -> int:
	return int(find(id).get("chapter", 0))


## True for the boss race that closes a chapter.
static func is_boss(id: String) -> bool:
	return bool(find(id).get("boss", false))


static func chapter_name_key(chapter: int) -> String:
	return "chapter.%d.name" % chapter


static func is_time_event(id: String) -> bool:
	return find(id).has("star_times")


static func reward_multiplier(id: String) -> float:
	return float(find(id).get("mult", 1.0))


## star_times, 2026-12-15 (headless PC runs of the starter car): three stars = a clean full-throttle lap with nitro plus about
## 12 %; two stars = the careful autopilot lap plus about 8 % (it opens the next event). The old limits gave three stars
## to any finished lap.
## Stars for a finish. Time events use the star_times table, drift events the star_scores table (score given),
## every other event the finishing position.
static func stars_for(id: String, time_s: float, position: int, score: float = -1.0) -> int:
	var ev: Dictionary = find(id)
	if ev.has("star_scores"):
		var earned: int = 0
		for limit: float in ev["star_scores"]:  # descending: 3, 2, 1 stars
			if score >= limit:
				earned += 1
		return maxi(earned, 1) if time_s > 0.0 else 0  # a finished drift session always earns a star
	if ev.has("star_times"):
		var stars: int = 0
		for limit: float in ev["star_times"]:
			if time_s <= limit:
				stars += 1
		return maxi(stars, 1) if time_s > 0.0 else 0
	if position < 1:
		return 0
	if ev.is_empty():
		return GameState.REWARD_STARS[position - 1] if position <= GameState.REWARD_STARS.size() else 0
	return 3 if position == 1 else (2 if position <= PODIUM_PLACES else 1)  # ladder events: finishing always earns a star


## The cash share of the reward multiplier: slower than rep and XP (GameState.CASH_MULT_POWER). Free races use it too.
static func cash_multiplier(id: String) -> float:
	return pow(reward_multiplier(id), GameState.CASH_MULT_POWER)


## Cash and rep a win pays on this event now (the preview shown on the select screen): a 3-star replay shows its lower rate.
static func win_rewards(id: String) -> Dictionary:
	return {"cash": GameState.win_cash(id), "rep": roundi(GameState.REWARD_REP[0] * reward_multiplier(id))}


## RaceConfig for id; null for an unknown id. race_scene reads it from Router params["config"].
static func config_for(id: String) -> RaceConfig:
	var ev: Dictionary = find(id)
	if ev.is_empty():
		return null
	var c := RaceConfig.new()
	c.event_id = id
	var car_id: String = CarCatalog.race_car_id()  # the player races the garage's selected car
	c.car_scene = CarCatalog.scene_path(car_id)
	c.car_spec_path = CarCatalog.spec_path(car_id)
	if ev.has("track"):
		c.track_scene = str(ev["track"])
	c.laps = int(ev["laps"])
	var skills := PackedFloat32Array()
	for s: float in ev["skills"]:
		skills.append(s)
	c.opponent_skills = skills
	c.opponent_count = skills.size()
	c.mode = mode_of(id)
	if c.mode == RaceConfig.MODE_ELIMINATION:
		c.laps = c.opponent_count  # cars - 1 laps: one car is out at the end of each lap
	if c.mode == RaceConfig.MODE_DRIFT:
		c.time_limit_s = float(ev.get("time_limit", 60.0))
	c.rival_mix = true
	c.rival_class = str(ev.get("cls", ""))
	c.boss_rival_key = str(ev.get("boss_rival", ""))
	c.traffic_enabled = bool(ev.get("traffic", false))
	c.time_of_day = str(ev.get("tod", "night"))
	c.weather = str(ev.get("weather", ""))
	c.reverse_route = bool(ev.get("reverse", false))
	c.pursuit = bool(ev.get("pursuit", false))
	c.pursuit_event = c.pursuit
	return c
