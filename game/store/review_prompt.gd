class_name ReviewPrompt
extends RefCounted
## Rating request by Apple's rules (ROADMAP step 8): only the system review sheet (SKStoreReviewController through the
## patched InAppStore plugin, tools/ios/patch_inappstore.py), never a custom "do you like it" card. Asked only after a
## race win, never in the first races, at most once per app version and at least MIN_DAYS apart; iOS adds its own cap
## (three sheets a year) and may show nothing. The state lives in its own small file, not in the save.

const STATE_PATH: String = "user://review_prompt.cfg"
const MIN_WINS: int = 3  ## the first wins are the tutorial ladder; ask once the player has chosen to keep playing
const MIN_DAYS: float = 30.0
const SINGLETON: String = "InAppStore"
const METHOD: String = "request_review"
## App Store numeric id of the game (App Store Connect > App Information > Apple ID). Empty until the record exists:
## the Settings Rate row stays hidden while it is empty.
const APP_STORE_ID: String = ""

static var state_path: String = STATE_PATH  ## tests point this at a scratch file


## Whether a win now may show the sheet. now_s: Unix seconds; version: the app version string.
static func should_ask(won: bool, wins: int, now_s: float, version: String) -> bool:
	if not won or wins < MIN_WINS:
		return false
	var cfg := ConfigFile.new()
	if cfg.load(state_path) != OK:
		return true
	if str(cfg.get_value("review", "version", "")) == version:
		return false
	return now_s - float(cfg.get_value("review", "asked_s", 0.0)) >= MIN_DAYS * 86400.0


## Call after a race: shows the system sheet when the rules allow and the device has it. Returns true when asked.
static func after_race(won: bool, wins: int) -> bool:
	var version: String = str(ProjectSettings.get_setting("application/config/version", "0"))
	var now_s: float = Time.get_unix_time_from_system()
	if not available() or not should_ask(won, wins, now_s, version):
		return false
	Engine.get_singleton(SINGLETON).call(METHOD)
	_remember(now_s, version)
	return true


static func available() -> bool:
	return Engine.has_singleton(SINGLETON) and Engine.get_singleton(SINGLETON).has_method(METHOD)


static func _remember(now_s: float, version: String) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("review", "asked_s", now_s)
	cfg.set_value("review", "version", version)
	cfg.save(state_path)


## The App Store page's write-review link for the Settings Rate row, or "" before the store record exists.
static func write_review_url() -> String:
	return "" if APP_STORE_ID == "" else "https://apps.apple.com/app/id%s?action=write-review" % APP_STORE_ID
