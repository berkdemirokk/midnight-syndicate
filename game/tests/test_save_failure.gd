extends "res://tests/test_case.gd"
## GameState._commit reports a failed write: save_failed fires, one throttled notice shows, the in-memory state is kept.
## A normal save emits nothing. Uses the autoload on temporary paths and restores it.

const OK_PATH: String = "user://test_save_failure.json"
const BAD_PATH: String = "user://no_such_dir_save_failure/x.json"


func _wipe() -> void:
	for p: String in [OK_PATH, OK_PATH + ".bak", OK_PATH + ".tmp", OK_PATH + ".bak.tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _notices() -> int:
	var n: int = 0
	for c: Node in tree.root.get_children():
		if c.name.begins_with("SaveNotice") and not c.is_queued_for_deletion():
			n += 1
	return n


func test_failed_commit_signals_and_notifies_once() -> void:
	var old_path: String = GameState.save_path
	GameState.open_profile(BAD_PATH)
	GameState._save_notice_ms = -GameState.SAVE_NOTICE_COOLDOWN_MS
	var fired: Array = [0]
	var cb := func() -> void: fired[0] += 1
	GameState.save_failed.connect(cb)
	var before: int = GameState.get_cash()
	GameState.add_cash(500)
	GameState.add_cash(500)
	check(fired[0] == 2, "each failed commit emits save_failed (got %d)" % fired[0])
	check(_notices() == 1, "a burst of failures shows the notice once (got %d)" % _notices())
	check(GameState.get_cash() == before + 1000, "no rollback: the in-memory cash stays")
	check(I18n.DICT.has("save.failed"), "notice text is in the l10n table")
	GameState.save_failed.disconnect(cb)
	for c: Node in tree.root.get_children():
		if c.name.begins_with("SaveNotice"):
			c.queue_free()
	GameState.open_profile(old_path)
	await frames(2)


func test_normal_commit_is_silent() -> void:
	var old_path: String = GameState.save_path
	_wipe()
	GameState.open_profile(OK_PATH)
	GameState._save_notice_ms = -GameState.SAVE_NOTICE_COOLDOWN_MS
	var fired: Array = [0]
	var cb := func() -> void: fired[0] += 1
	GameState.save_failed.connect(cb)
	GameState.add_cash(100)
	check(fired[0] == 0, "a good save does not emit save_failed")
	check(_notices() == 0, "a good save shows no notice")
	check(FileAccess.file_exists(OK_PATH), "the profile was written")
	GameState.save_failed.disconnect(cb)
	_wipe()
	GameState.open_profile(old_path)


## A failed write leaves the last good save on disk untouched, and the next commit that can write saves the whole
## in-memory profile, the progress made while saving failed included.
func test_failure_keeps_last_good_save_and_next_commit_retries() -> void:
	var old_path: String = GameState.save_path
	_wipe()
	GameState.open_profile(OK_PATH)
	GameState._save_notice_ms = -GameState.SAVE_NOTICE_COOLDOWN_MS
	GameState.add_cash(100)
	var good_cash: int = GameState.get_cash()
	GameState.save_path = BAD_PATH  # the disk stops accepting writes
	GameState.add_cash(50)
	GameState.open_profile(OK_PATH)  # what a relaunch now would load
	check(GameState.get_cash() == good_cash, "the last good save is intact after a failed write (got %d, want %d)" % [GameState.get_cash(), good_cash])
	GameState.save_path = BAD_PATH
	GameState.add_cash(50)
	var mem_cash: int = GameState.get_cash()
	GameState.save_path = OK_PATH  # the disk accepts writes again
	GameState.add_cash(10)
	GameState.open_profile(OK_PATH)
	check(GameState.get_cash() == mem_cash + 10, "the retry saved the progress made while writes failed (got %d, want %d)" % [GameState.get_cash(), mem_cash + 10])
	for c: Node in tree.root.get_children():
		if c.name.begins_with("SaveNotice"):
			c.queue_free()
	_wipe()
	GameState.open_profile(old_path)
	await frames(2)
