extends TTest
## The orderly close (`TGameQuit`): installed on the root by the boot, it takes over closing the
## window and the back button, so the game frees everything before the process ends. Closing itself
## is tried with two games in `~/.cache/tessera_tests/threads/` (it ends the process).


func run() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var accept_before: bool = tree.auto_accept_quit
	var back_before: bool = tree.quit_on_go_back
	TGameQuit.install()
	await process_frame
	await process_frame
	var node: TGameQuit = TGameQuit.instance()
	check(node != null and node.is_inside_tree() and node.get_parent() == tree.root, "the close node is on the root")
	check(node != null and node.process_mode == Node.PROCESS_MODE_ALWAYS, "and keeps running while the game is paused")
	check(not tree.auto_accept_quit, "closing the window goes through it")
	check(not tree.quit_on_go_back, "and so does the back button")
	check(not TGameQuit.is_quitting(), "nothing is closing yet")
	TGameQuit.install()
	await process_frame
	check_eq(tree.root.find_children("*", "TGameQuit", false, false).size(), 1, "installing twice adds one node")
	if node != null:
		node.queue_free()
	await process_frame
	tree.auto_accept_quit = accept_before
	tree.quit_on_go_back = back_before
	check(TGameQuit.instance() == null, "a freed node is forgotten")
	check_eq(TNetWebRtcTransport._stun_host("stun:stun.l.google.com:19302"), "stun.l.google.com", "a STUN server's host is read from its URL")
	var rtc: TNetWebRtcTransport = TNetWebRtcTransport.new(TNetRoomSignaling.new())
	check_eq(rtc.stun_urls(), Array(rtc.stun_servers), "before any lookup the STUN servers go by name")
