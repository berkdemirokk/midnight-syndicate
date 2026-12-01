extends "res://tests/test_case.gd"
## Window close (X) releases the music like the Quit button does. quit_on_close is off, so the test process keeps running.


func test_close_request_releases_music_and_takes_over_quit() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var saved_accept: bool = tree.auto_accept_quit
	var m: MusicPlayer = MusicPlayer.get_instance()
	await frames(3)  # get_instance adds the node deferred
	check(m != null and m.is_inside_tree(), "music player not in the tree")
	check(not tree.auto_accept_quit, "window close would quit before the music is released")
	m.quit_on_close = false
	m.play_menu(0.0)
	await frames(2)
	m._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await frames(4)
	check(m.current_track() == &"", "music still selected after the window close")
	check(m.current_player().stream == null, "music stream still held after the window close")
	m.quit_on_close = true
	tree.auto_accept_quit = saved_accept
	await cleanup([m])  # frees the node, so the test leaves no music player behind for the exit check
