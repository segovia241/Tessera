extends TTest

const ROWS: PackedStringArray = [
	"##########",
	"#........#",
	"#........#",
	"#........#",
	"#........#",
	"##########",
]
const GAME: String = "multiplayer_menu_test"
const TIMEOUT_MS: int = 5000


func run() -> void:
	var holder: Node = Node.new()
	root.add_child(holder)
	var host_map: TesseraMap = _make_map("Town", Vector2i(1, 1), false)
	var client_map: TesseraMap = _make_map("Town", Vector2i(4, 3), true)
	for m: TesseraMap in [host_map, client_map]:
		var side: Node = Node.new()
		holder.add_child(side)
		side.add_child(m)
	await process_frame
	var host_menu: TesseraMultiplayerMenu = host_map.get_node("Menu") as TesseraMultiplayerMenu
	var client_menu: TesseraMultiplayerMenu = client_map.get_node("Menu") as TesseraMultiplayerMenu
	_check_closed_and_toggle(host_menu)
	_check_layout(host_menu)
	_check_offline_errors(host_menu)
	await _check_session(host_map, client_map, host_menu, client_menu)
	_check_invite_flow(host_menu)
	holder.queue_free()
	await process_frame
	await _check_fit()


func _check_fit() -> void:
	TLocale.register_csv("res://addons/tessera_runtime/i18n/runtime.csv")
	for locale: String in ["en", "es"]:
		TLocale.set_locale(locale)
		for s: Vector2i in [Vector2i(256, 192), Vector2i(144, 256), Vector2i(960, 540)]:
			var vp: SubViewport = SubViewport.new()
			vp.size = s
			root.add_child(vp)
			var menu: TesseraMultiplayerMenu = TesseraMultiplayerMenu.new()
			menu.remember_name = false
			vp.add_child(menu)
			await process_frame
			menu.open()
			await process_frame
			await process_frame
			var tag: String = "%s %dx%d" % [locale, s.x, s.y]
			if locale == "es":
				check_eq(menu.host_button.text, "Crear partida", "%s: menu translated" % tag)
			var issues: PackedStringArray = TUiFit.problems(menu.overlay, Rect2(Vector2.ZERO, Vector2(s)))
			check(issues.is_empty(), "%s: nothing cut or outside: %s" % [tag, "; ".join(issues)])
			vp.queue_free()
			await process_frame
	TLocale.set_locale("en")


func _make_tileset() -> TileSet:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "blocked")
	ts.set_custom_data_layer_type(0, TYPE_BOOL)
	var img: Image = Image.create(32, 16, false, Image.FORMAT_RGBA8)
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(img)
	source.texture_region_size = Vector2i(16, 16)
	ts.add_source(source, 0)
	source.create_tile(Vector2i(0, 0))
	source.get_tile_data(Vector2i(0, 0), 0).set_custom_data("blocked", false)
	source.create_tile(Vector2i(1, 0))
	source.get_tile_data(Vector2i(1, 0), 0).set_custom_data("blocked", true)
	return ts


func _make_map(map_name: String, player_cell: Vector2i, show_local: bool) -> TesseraMap:
	var map: TesseraMap = TesseraMap.new()
	map.name = map_name
	var ground: TileMapLayer = TileMapLayer.new()
	ground.tile_set = _make_tileset()
	map.add_child(ground)
	for y: int in ROWS.size():
		for x: int in ROWS[y].length():
			ground.set_cell(Vector2i(x, y), 0, Vector2i(1 if ROWS[y][x] == "#" else 0, 0))
	var actors: Node2D = Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	map.add_child(actors)
	var player: TesseraPlayer = TesseraPlayer.new()
	player.name = "Player"
	player.camera_follow = false
	player.position = Vector2(player_cell.x * 16 + 8, player_cell.y * 16 + 16)
	actors.add_child(player)
	var net: TesseraNetwork = TesseraNetwork.new()
	net.name = "Network"
	net.command_line = false
	net.use_upnp = false
	net.game_id = GAME
	map.add_child(net)
	var tags: TesseraNameTags = TesseraNameTags.new()
	tags.name = "NameTags"
	tags.show_local = show_local
	map.add_child(tags)
	var menu: TesseraMultiplayerMenu = TesseraMultiplayerMenu.new()
	menu.name = "Menu"
	menu.remember_name = false
	map.add_child(menu)
	return map


func _wait_until(done: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + TIMEOUT_MS
	while Time.get_ticks_msec() < deadline:
		await physics_frame
		if done.call():
			return true
	return false


func _key(code: Key) -> InputEventKey:
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	return ev


func _check_closed_and_toggle(menu: TesseraMultiplayerMenu) -> void:
	check(menu.network != null and menu.network.name == "Network", "menu finds the network of its map")
	check(not menu.is_open() and not menu.overlay.visible, "menu starts closed")
	check(menu.open_button.visible, "open button shown")
	check_eq(menu.root_control.mouse_filter, Control.MOUSE_FILTER_IGNORE, "closed menu lets input through")
	check_eq(menu.open_button.focus_mode, Control.FOCUS_NONE, "open button never takes keyboard focus")
	check_eq(menu.mode(), TesseraMultiplayerMenu.Mode.OFFLINE, "offline mode")
	var player: TesseraPlayer = menu.network.map.get_players()[0]
	var pc: TPlayerController = player.player_controller
	menu.open_button.pressed.emit()
	check(menu.is_open() and not menu.open_button.visible, "open button opens the menu")
	check(pc.is_locked() and pc.is_locked_by(menu), "player stands still while the menu is open")
	check_eq(root.gui_get_focus_owner(), menu.host_button, "first action focused for keyboard and gamepad")
	menu.close_button.pressed.emit()
	check(not menu.is_open(), "close button closes the menu")
	check(not pc.is_locked(), "player moves again after closing")
	check(root.gui_get_focus_owner() == null, "focus released after closing")
	menu.open()
	menu.name_field.grab_focus()
	var escape: InputEventAction = InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true
	root.push_input(escape)
	check(not menu.is_open(), "one Escape closes the menu even from a text field")
	check_eq(TGameInput.buttons(menu.toggle_action), PackedInt32Array([TPad.MINUS]), "menu toggles with the minus button")
	var keys: Array[InputEvent] = TInputBindings.shared().events(TPad.MINUS, TInputBindings.KEYBOARD)
	var toggle: InputEvent = _key(KEY_TAB)
	if not keys.is_empty():
		var key: InputEventKey = (keys[0] as InputEventKey).duplicate() as InputEventKey
		key.pressed = true
		toggle = key
	menu._unhandled_input(toggle)
	check(menu.is_open(), "toggle key opens the menu")
	var touch_minus: InputEventAction = InputEventAction.new()
	touch_minus.action = TPad.action(TPad.MINUS)
	touch_minus.pressed = true
	menu._unhandled_input(touch_minus)
	check(not menu.is_open(), "minus from the touch pad closes the menu")
	menu._unhandled_input(toggle)
	check(menu.is_open(), "toggle key opens the menu again")
	var cancel: InputEventAction = InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	root.push_input(cancel)
	check(not menu.is_open(), "cancel closes the menu")
	pc.locked = true
	menu.open()
	menu.close()
	check(pc.locked and pc.is_locked(), "a lock set by the game is kept")
	pc.locked = false
	var cutscene: RefCounted = RefCounted.new()
	menu.open()
	pc.lock(cutscene)
	menu.close()
	check(pc.is_locked() and pc.is_locked_by(cutscene), "a lock taken while the menu is open is kept")
	pc.unlock(cutscene)
	check(not pc.is_locked(), "unlocked once every owner let go")


func _check_layout(menu: TesseraMultiplayerMenu) -> void:
	check(menu.metrics != null and menu.root_control.theme != null, "runtime theme applied")
	if menu.metrics == null:
		return
	check(menu.metrics.font_size >= menu.min_font_size, "text not smaller than the minimum")
	check(menu.metrics.touch >= menu.metrics.font_size + 4, "touch rows taller than the text")
	check(menu.metrics.touch >= ceili(48.0 * menu.metrics.dp), "touch target at least 48 dp")
	for c: Control in [menu.host_button, menu.join_button, menu.leave_button, menu.copy_button, menu.name_field, menu.address_field]:
		check(c.custom_minimum_size.y >= menu.metrics.touch, "%s tall enough to tap" % c.get_class())
	var rtc: bool = menu.network.webrtc_available()
	check_eq(menu.webrtc_note.visible, not rtc, "WebRTC note only without the plugin")
	check_eq(menu.invite_host_button.visible, rtc, "invite host button follows WebRTC support")
	check_eq(menu.invite_join_button.visible, rtc, "invite join button follows WebRTC support")


func _check_offline_errors(menu: TesseraMultiplayerMenu) -> void:
	menu.open()
	menu.name_field.text = "  Host  "
	menu.name_field.text_changed.emit(menu.name_field.text)
	check_eq(menu.network.player_name, "Host", "name field sets the player name")
	menu.port_field.text = "12"
	menu.host_button.pressed.emit()
	check(menu.status_is_error() and menu.status_text().contains("port"), "bad port explained")
	check_eq(menu.mode(), TesseraMultiplayerMenu.Mode.OFFLINE, "bad port does not host")
	menu.port_field.text = "47800"
	menu.address_field.text = ""
	menu.join_button.pressed.emit()
	check(menu.status_is_error() and menu.status_text().contains("address"), "missing address explained")
	menu.network.status_changed.emit("could not open UDP port 1")
	check(not menu.status_is_error() and menu.status_text() == "Could not open UDP port 1.", "network status shown as plain information")
	menu.network.session_failed.emit("connection timed out")
	check(menu.status_is_error() and menu.status_text() == "Could not connect: connection timed out.", "session failure shown as an error")
	check_eq(menu.mode(), TesseraMultiplayerMenu.Mode.OFFLINE, "missing address does not join")


func _check_session(host_map: TesseraMap, client_map: TesseraMap, host_menu: TesseraMultiplayerMenu,
		client_menu: TesseraMultiplayerMenu) -> void:
	var host_net: TesseraNetwork = host_menu.network
	var client_net: TesseraNetwork = client_menu.network
	var host_tags: TesseraNameTags = host_map.get_node("NameTags") as TesseraNameTags
	var client_tags: TesseraNameTags = client_map.get_node("NameTags") as TesseraNameTags
	var port: int = 0
	for attempt: int in 10:
		host_menu.port_field.text = str(randi_range(41000, 60000))
		host_menu.host_button.pressed.emit()
		if host_net.is_host():
			port = host_net.port
			break
	check(port > 0, "host button hosts with ENet")
	if port == 0:
		return
	check_eq(host_menu.mode(), TesseraMultiplayerMenu.Mode.HOST_DIRECT, "host mode")
	check(not host_menu.name_field.editable, "name locked while online")
	check(host_menu.leave_button.is_visible_in_tree() and host_menu.leave_button.text == "Leave", "leave button shown")
	check(not host_menu.host_button.is_visible_in_tree(), "host button hidden while online")
	check(host_menu.host_info_label.text.contains("Port: %d" % port), "host info shows the port")
	check(host_menu.host_info_label.text.contains("forwarded"), "host info explains port forwarding without UPnP")
	check(host_menu.status_text().begins_with("Hosting"), "status says hosting")
	check(not host_menu.status_is_error(), "starting clears the previous error style")
	check(host_menu.players_label.text.contains("Host (you)"), "player list shows the host")
	check_eq(host_menu.open_button.text, "Players: 1", "open button shows the player count")
	host_net.upnp_finished.emit(true, "203.0.113.7", "port mapped")
	check(host_menu.host_info_label.text.contains("203.0.113.7:%d" % port), "UPnP result shows the public address")
	host_net.upnp_finished.emit(false, "", "the router does not support UPnP")
	check(host_menu.host_info_label.text.contains("Router: The router does not support UPnP."), "UPnP failure shown")
	client_net.players_pass_through_mode = TesseraNetwork.PassThrough.OFF
	check(not client_net.players_pass_through(), "offline the network reports its own setting")
	check(host_net.players_pass_through(), "the project setting is on by default")
	client_menu.open()
	client_menu.name_field.text = "Guest"
	client_menu.name_field.text_changed.emit("Guest")
	client_menu.port_field.text = str(port)
	client_menu.address_field.text = "127.0.0.1"
	client_menu.join_button.pressed.emit()
	check_eq(client_menu.mode(), TesseraMultiplayerMenu.Mode.JOIN_DIRECT, "join button starts joining")
	check(client_menu.leave_button.text == "Cancel", "cancel while connecting")
	var joined: bool = await _wait_until(func() -> bool:
		return client_net.is_online() and not client_net.sync.is_waiting_snapshot() \
			and host_tags.tag_count() == 1 and client_tags.tag_count() == 1)
	check(joined, "client joins through the menu")
	if not joined:
		host_net.leave()
		client_net.leave()
		return
	var id: int = client_net.session.local_peer_id()
	var tag: Label = host_tags.tag_for(id)
	check(tag != null and tag.text == "Guest", "host shows the guest's name tag")
	check(tag != null and tag.get_parent() == host_net.remote_node(id), "name tag follows the remote character")
	check(tag != null and tag.position.y < 0.0, "name tag sits above the character")
	var host_tag: Label = client_tags.tag_for(TNetSession.AUTHORITY)
	check(host_tag != null and host_tag.text == "Host", "guest shows the host's name tag")
	check(host_tags.local_tag() == null, "no local tag unless asked")
	var own: Label = client_tags.local_tag()
	check(own != null and own.text == "Guest", "local tag when show_local is on")
	check_eq(host_menu.status_text(), "Guest joined.", "host status announces the guest")
	var remote: TesseraActor = host_net.remote_node(id)
	if remote != null and tag != null:
		var img: Image = Image.create(48, 96, false, Image.FORMAT_RGBA8)
		remote.sheet = ImageTexture.create_from_image(img)
		host_tags.refresh_tag(id)
		check_eq(tag.position.y, -24.0 - host_tags.gap - (host_tags.font_size + host_tags.outline_size * 2 + 2), "tag moves above a taller sheet")
	check(client_net.players_pass_through() and client_map.world.players_pass_through, "the guest follows the host's pass-through")
	var mine: TActor = client_net.player.actor if client_net.player != null else null
	var host_copy: TActor = client_net.sync.remote_actor(TNetSession.AUTHORITY)
	if mine != null and host_copy != null and own != null and host_tag != null:
		var back: Vector2i = mine.cell
		client_map.world.place_actor(mine, host_copy.cell)
		await process_frame
		await process_frame
		check_eq(client_tags.stack_rank(TNetSession.AUTHORITY), 0, "the lower peer id keeps the bottom tag")
		check_eq(client_tags.stack_rank(id), 1, "a player sharing the cell stacks its tag above")
		check(own.position.y < host_tag.position.y, "stacked tags do not overlap")
		var y: float = own.position.y
		await process_frame
		check_eq(own.position.y, y, "stacked tags stay still")
		client_map.world.place_actor(mine, back)
		await process_frame
		check_eq(client_tags.stack_rank(id), 0, "the tag drops back once the cell is not shared")
	_check_remote_order(host_net, host_map, id)
	check(host_menu.players_label.text.contains("Guest"), "host player list has the guest")
	check(client_menu.players_label.text.contains("Guest (you)") and client_menu.players_label.text.contains("Host"), "guest player list")
	check_eq(client_menu.leave_button.text, "Leave", "leave once connected")
	client_net.session_failed.emit("connection lost")
	check(client_tags.tag_count() == 0 and client_tags.local_tag() == null, "tags removed when the session fails")
	check(client_menu.status_is_error(), "failure shown in the guest menu")
	client_menu.leave_button.pressed.emit()
	check_eq(client_menu.status_text(), "You left the session.", "guest status after leaving")
	check_eq(client_menu.mode(), TesseraMultiplayerMenu.Mode.OFFLINE, "guest back offline")
	check(client_menu.host_button.is_visible_in_tree() and client_menu.name_field.editable, "offline controls back")
	check(client_tags.tag_count() == 0 and client_tags.local_tag() == null, "guest tags removed")
	var gone: bool = await _wait_until(func() -> bool: return host_tags.tag_count() == 0)
	check(gone, "host removes the tag when the guest leaves")
	check_eq(host_menu.status_text(), "Guest left.", "host status says the guest left")
	host_menu.leave_button.pressed.emit()
	check_eq(host_menu.mode(), TesseraMultiplayerMenu.Mode.OFFLINE, "host back offline")
	check_eq(host_menu.open_button.text, "Multiplayer", "open button back to its label")


func _check_remote_order(net: TesseraNetwork, map: TesseraMap, guest: int) -> void:
	var late: TActor = TActor.new(Vector2i(7, 4))
	var early: TActor = TActor.new(Vector2i(8, 4))
	map.world.add_actor(late)
	map.world.add_actor(early)
	net._on_player_spawned(4, late, map.world)
	net._on_player_spawned(3, early, map.world)
	var n3: TesseraActor = net.remote_node(3)
	var n4: TesseraActor = net.remote_node(4)
	var real: TesseraActor = net.remote_node(guest)
	check(n3 != null and n4 != null and n3.get_index() < n4.get_index(), "remote nodes spawned out of order are kept in peer id order")
	if n3 != null and n4 != null and real != null:
		check_eq(real.get_index() > n4.get_index(), guest > 4, "the real guest sits by peer id among them")
	net._on_player_despawned(3, early, map.world)
	net._on_player_despawned(4, late, map.world)
	map.world.remove_actor(late.id)
	map.world.remove_actor(early.id)


func _check_invite_flow(menu: TesseraMultiplayerMenu) -> void:
	var net: TesseraNetwork = menu.network
	var t: TNetWebRtcTransport = TNetWebRtcTransport.new()
	t.is_host = true
	net.transport = t
	menu.refresh()
	check_eq(menu.mode(), TesseraMultiplayerMenu.Mode.HOST_INVITE, "invite host mode")
	check(menu.create_invite_button.is_visible_in_tree(), "create invite button for the host")
	check(not menu.copy_button.is_visible_in_tree(), "no code to copy yet")
	check(menu.in_title.text.contains("answer"), "host pastes an answer code")
	net.invite_code_ready.emit("T1.invite")
	check_eq(menu.out_field.text, "T1.invite", "invite code shown")
	check(menu.copy_button.is_visible_in_tree() and not menu.out_field.editable, "invite code ready to copy")
	check(menu.status_text().begins_with("Invite code ready"), "status says the invite is ready")
	menu.copy_button.pressed.emit()
	check(menu.status_text().begins_with("Code copied"), "copy reports success")
	menu.in_field.text = ""
	menu.submit_button.pressed.emit()
	check(menu.status_is_error() and menu.status_text().contains("Paste"), "empty answer explained")
	t.is_host = false
	menu.out_field.text = ""
	menu.refresh()
	check_eq(menu.mode(), TesseraMultiplayerMenu.Mode.JOIN_INVITE, "invite join mode")
	check(not menu.create_invite_button.is_visible_in_tree(), "joiner cannot create invites")
	check(menu.in_title.text.contains("invite"), "joiner pastes the invite code")
	net.invite_code_ready.emit("T1.answer")
	check(menu.out_title.text.contains("host") and menu.status_text().begins_with("Answer code ready"), "answer code ready for the host")
	menu.leave_button.pressed.emit()
	check(net.transport == null, "leave closes the invite transport")
	check_eq(menu.mode(), TesseraMultiplayerMenu.Mode.OFFLINE, "offline after cancelling invites")
	check_eq(menu.status_text(), "Offline.", "status after cancelling")
	menu.close()
