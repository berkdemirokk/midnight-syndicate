extends RefCounted
## Preloaded by ChaseCamera as ChaseCamera.ViewStore (no class_name, so no import pass is needed).
## Remembers the player's race camera view between sessions in its own small file (user://camera_view.cfg).
## Kept out of Settings (game/core/settings.gd belongs to another lane); folding it into the main settings save
## is a one-line follow-up there.

const PATH: String = "user://camera_view.cfg"
const SECTION: String = "camera"
const KEY: String = "view"


static func load_view(fallback: String, path: String = PATH) -> String:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return fallback
	return str(cfg.get_value(SECTION, KEY, fallback))


static func save_view(view: String, path: String = PATH) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, KEY, view)
	return cfg.save(path) == OK
