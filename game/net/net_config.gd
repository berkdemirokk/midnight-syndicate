class_name NetConfig
extends RefCounted
## The lobby is visible by default. A connection starts only on an explicit host or join action.
## The server binds 127.0.0.1 unless a LAN address is passed explicitly, or the host chooses internet hosting
## (NetSession.host_internet: every interface, a router port through UPnP, an invite code; docs/design/ONLINE_INTERNET.md).

const ENABLED: bool = true
const FLAG: String = "--experimental-online"
const PROTOCOL_VERSION: int = 3  ## selected stock cars and revised room rules are mandatory on every peer
const DEFAULT_PORT: int = 24580
const DEFAULT_BIND: String = "127.0.0.1"
const MAX_PLAYERS: int = 8  ## the grid has 8 slots
const MIN_START_READY: int = 2  ## at least two drivers, with everyone in the room ready
const MAX_LAPS: int = 5
const DEFAULT_CAR: String = "noctra_sable"  ## standalone tools without a player profile
const PING_EVERY_S: float = 1.0
const SNAP_HZ: float = 20.0  ## client car state rate
const INTERP_DELAY_S: float = 0.1  ## remote cars are drawn this far behind the newest snapshot
const EXTRAPOLATE_MAX_S: float = 0.25  ## a remote car with no newer snapshot keeps its last speed this long, then stands
const GRID_LOAD_TIMEOUT_S: float = 60.0
const COUNTDOWN_S: float = 3.0
const RECONNECT_GRACE_S: float = 20.0  ## a player who drops out of a race keeps the seat this long (sim clock) to rejoin
const FINISH_WAIT_S: float = 15.0  ## after the first finish, unfinished cars get this long, then DNF
const MAX_SPEED_MS: float = 120.0  ## server rejects faster states
const JUMP_FACTOR: float = 1.5  ## allowed position jump = max speed * dt * JUMP_FACTOR + JUMP_SLACK_M
const JUMP_SLACK_M: float = 2.0
const RESET_TRIGGER_M: float = 12.0  ## client: a move this long between two sent states counts as a reset
const MAX_STATES_PER_S: int = 40  ## server: states accepted per car per second (2 x SNAP_HZ), the rest are dropped
const MAX_PROGRESS_JUMPS: int = 200  ## server: bad track projections per car before it is DNF (about 3 s at 60 fps)
const MAX_NAME_LEN: int = 24
const MAX_PACKET_BYTES: int = 65536
const SERVER_CHANNEL: int = 0
const TRACK_SCENE: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"  ## the race track, chosen by the server
const TRACK_ALLOW: PackedStringArray = [
	TRACK_SCENE,
	"res://world/istanbul_galata/istanbul_galata.tscn",
	"res://world/istanbul_dolapdere/istanbul_dolapdere.tscn",
	"res://world/istanbul_maslak/istanbul_maslak.tscn",
	"res://world/istanbul_nisantasi/istanbul_nisantasi.tscn",
	"res://world/istanbul_taksim/istanbul_taksim.tscn",
	"res://world/istanbul_yildirim/istanbul_yildirim.tscn",
]
const ORDER_HZ: float = 4.0  ## server: live standings (place, lap, metres) for every racer
const CODE_LEN: int = 6  ## join code length, chosen by the host (random unless --code= is given)
const CODE_ALPHABET: String = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"  ## no look-alikes: 0, O, 1, I, L are left out
const HELLO_WINDOW_S: float = 10.0  ## server: hello attempts are counted per remote address over this window
const HELLO_MAX: int = 5  ## server: hello attempts allowed per address in the window (wrong codes count too)
const HELLO_DEADLINE_S: float = 5.0  ## server: a connection must send a valid hello within this many seconds
const INTERNET_BIND: String = "*"  ## internet hosting listens on every interface: the router forwards to the LAN address
const UPNP_DISCOVER_MS: int = 2000  ## how long the router search waits for an answer
const CONNECT_TIMEOUT_S: float = 10.0  ## client: no answer from the host for this long is reported as unreachable
const PEER_TIMEOUT_MIN_MS: int = 15000  ## a silent peer is dropped no sooner than this (ENet's own 5 s dropped a client while it loaded the track)
const PEER_TIMEOUT_MAX_MS: int = 30000  ## and no later than this


## The track scene a start message names when it is allow-listed, else "" (the development circuit).
static func track_for(path: String) -> String:
	return path if TRACK_ALLOW.has(path) else ""


## Client: false when the server names a track this client cannot race (not allow-listed or missing here). Racing
## the development circuit instead would put this client on a different road from the server, so it must refuse.
static func track_usable(path: String) -> bool:
	return path == "" or (TRACK_ALLOW.has(path) and ResourceLoader.exists(path))


## A peer supplies only an ID. CarCatalog checks membership before resolving either local resource path.
## The standalone -s LAN runner compiles before autoloads exist, so defer the catalog dependency.
static func car_usable(id: Variant) -> bool:
	if not id is String or id.is_empty() or id.length() > 64:
		return false
	var catalog: Script = load("res://vehicles/car_catalog.gd")
	return catalog.is_available(id)


static func rules_usable(track: Variant, laps: Variant) -> bool:
	return track is String and laps is int and laps >= 1 and laps <= MAX_LAPS and track_usable(track)


## True when the server may bind this address: loopback always, anything else only when given with --address.
static func bind_allowed(address: String) -> bool:
	if address == DEFAULT_BIND:
		return true
	return address != "" and address == cmdline_value("address", "")


## True when the online menu entry and the network code may run.
static func is_enabled() -> bool:
	return ENABLED or OS.get_cmdline_user_args().has(FLAG) or OS.get_cmdline_args().has(FLAG)


## Reads --key=value from the user command line (after --), else default.
static func cmdline_value(key: String, default: String) -> String:
	var prefix: String = "--%s=" % key
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return default
