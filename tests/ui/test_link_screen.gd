extends TTest
## The connection screen (`TBw2LinkScreen`, screen `link`): the module's own scene, one offline page,
## and Kuronia's C-Gear scene with its hub (`hub_page`): the section buttons, B going back to the
## hub, a room found on the local network joined from the list, a room opened and a second game
## joining it, the room page with both players and one way back (leave), leaving it; the panel
## sliding in and out; the sound of every action (pokebw2's C-Gear and connection menu sounds,
## through `TAudio.last_ui`, by pad and by touch, and the keyboard's own); the touch way back of the
## address keyboard; the field frozen while it is open (no one moving, no wild Pokémon, no
## encounter); the field's shortcut (`TBw2LinkShortcut`: L and its button open the screen and close
## it again, B goes back to the map, a required flag). Both games run in this process, each on a map
## with its own `TesseraNetwork`; the screen's map is the current scene.

const ROWS: PackedStringArray = [
	"######",
	"#....#",
	"#....#",
	"######",
]
const GAME: String = "link_screen_test"
const MODULE_SCENE: String = "res://addons/tessera_pokebw2/screens/link/bw2_link_screen.tscn"
const CGEAR_SCENE: String = "res://addons/tessera_kuronia/screens/link/kuronia_cgear_screen.tscn"
const TIMEOUT_MS: int = 6000

var screen_map: TesseraMap = null
var other_map: TesseraMap = null


func run() -> void:
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/link_screen/settings.cfg")
	TGameBoot.ensure()
	TSave.new_game()
	TSave.state().player_name = "Nate"
	screen_map = _make_map(47861)
	other_map = _make_map(47862)
	for map: TesseraMap in [screen_map, other_map]:
		var side: Node = Node.new()
		root.add_child(side)
		side.add_child(map)
	current_scene = screen_map.get_parent()
	await _frames(3)
	await _check_module_scene()
	if ResourceLoader.exists(CGEAR_SCENE):
		await _check_hub()
		await _check_join_from_list()
		await _check_host_and_guest()
		await _check_sounds()
		await _check_pause()
		await _check_shortcut()
	TGameScreens.close_all()
	_network(other_map).leave()
	_network(screen_map).leave()
	await _frames(3)


func _check_module_scene() -> void:
	var screen: TBw2LinkScreen = _open(MODULE_SCENE)
	await _frames(3)
	check(screen.network == _network(screen_map), "the screen takes the network of the current map")
	check(screen.offline_page.visible and not screen.online_page.visible, "without a hub: the offline page")
	check(screen.items.has(screen.host_row) and screen.items.has(screen.back_button), "with its rows and the back button")
	screen.back_button.pressed.emit()
	await _frames(2)
	check(not TGameScreens.any_open(), "back closes it")


func _check_hub() -> void:
	var screen: TBw2LinkScreen = _open(CGEAR_SCENE)
	await _frames(3)
	check(screen.hub_page.visible and not screen.menu_frame.visible, "the C-Gear opens on its hub")
	check(not screen.lan_page.visible and not screen.internet_page.visible and not screen.online_page.visible, "no section shows yet")
	check(screen.panel != null and screen.is_sliding(), "its panel slides in")
	check(screen.panel.position.x > screen._panel_place.x, "from the right, where the field button is")
	await _wait_until(func() -> bool: return not screen.is_sliding())
	check_eq(screen.panel.position, screen._panel_place, "and stops at its place in the scene")
	var codes: bool = screen.network.webrtc_available()
	check(not screen.internet_button.unavailable, "internet is offered, with or without the WebRTC plugin")
	check(screen.items.has(screen.lan_button) and screen.items.has(screen.join_button) and screen.items.has(screen.internet_button),
		"local network, address and internet on the hub")
	check(not screen.items.has(screen.back_button) and not screen.items.has(screen.host_row), "nothing of the sections on the hub")
	screen.select_item(screen.join_button)
	check_eq(screen.hint_label.text, tr(screen.join_button.hint), "the selected button's hint shows")
	screen.lan_button.pressed.emit()
	await _frames(2)
	check(screen.lan_page.visible and screen.menu_frame.visible and not screen.hub_page.visible, "local network opens its page")
	check(screen.items.has(screen.host_row) and screen.items.has(screen.back_button) and not screen.items.has(screen.lan_button),
		"its items: open a room, the rooms, back")
	check(screen._action(&"cancel"), "B is used by the section")
	await _frames(2)
	check(screen.hub_page.visible and not screen.lan_page.visible and TGameScreens.top() == screen, "B goes back to the hub")
	check(screen.selected_item() == screen.lan_button, "with the section's button selected")
	screen.lan_button.pressed.emit()
	await _frames(2)
	screen.back_button.pressed.emit()
	await _frames(2)
	check(screen.hub_page.visible and TGameScreens.top() == screen, "the return button goes back to the hub too")
	screen.internet_button.pressed.emit()
	await _frames(2)
	check(screen.internet_page.visible, "internet opens its page")
	check_eq(screen.code_button.unavailable, not codes, "a code works only with the WebRTC plugin")
	check_eq(screen.codes_unavailable.visible, not codes, "and the page says why when it is missing")
	check(screen.items.has(screen.code_button) and screen.items.has(screen.internet_host_row), "both rows reachable by the cursor")
	screen.back_button.pressed.emit()
	await _frames(2)
	screen.join_button.pressed.emit()
	await _frames(5)
	var keyboard: TNameInputScreen = TGameScreens.top() as TNameInputScreen
	check(keyboard != null, "the address button asks for the address")
	if keyboard != null:
		check(keyboard.cancel_button != null and keyboard.cancel_button.visible, "the keyboard shows its touch back button")
		keyboard.type_character("1")
		keyboard.cancel_button.pressed.emit()
		await _frames(3)
	check(TGameScreens.top() == screen and screen.hub_page.visible, "touching it, even with text written, comes back to the hub")
	screen._action(&"cancel")
	check(screen.is_sliding() and TGameScreens.top() == screen, "B on the hub slides the panel out first")
	var closed: bool = await _wait_until(func() -> bool: return not TGameScreens.any_open())
	check(closed, "then the screen closes")


func _check_join_from_list() -> void:
	var other: TesseraNetwork = _network(other_map)
	other.player_name = "Rosa"
	check_eq(other.host_enet(), OK, "the other game opens a room on the local network")
	var screen: TBw2LinkScreen = _open(CGEAR_SCENE)
	await _frames(2)
	screen.lan_button.pressed.emit()
	var listed: bool = await _wait_until(func() -> bool: return screen.rooms.get_child_count() > 0)
	check(listed, "its room shows in the list")
	if not listed:
		screen.close()
		other.leave()
		return
	var row: TBw2LinkRow = screen.rooms.get_child(0) as TBw2LinkRow
	check(row.name_label.text.contains("Rosa"), "named after its host (%s)" % row.name_label.text)
	check(screen.items.has(row), "and the cursor reaches it")
	row.pressed.emit()
	check_eq(TAudio.last_ui(), screen.button_sound, "touching it, a section's button: SEQ_SE_SYS_69")
	var joined: bool = await _wait_until(func() -> bool: return screen._online() and screen.players.get_child_count() == 2)
	check(joined, "pressing it joins the room")
	check(screen.online_page.visible and not screen.lan_page.visible, "the room page shows")
	check(screen.room_name_label.text.contains("Rosa"), "with the host's room name")
	check(screen.items.has(screen.leave_button), "leave is on the room page")
	check(not screen.back_button.is_visible_in_tree() and not screen.items.has(screen.back_button),
		"and it is the one way back: the return button hides")
	screen.leave_button.pressed.emit()
	await _frames(3)
	check(not screen._online() and screen.lan_page.visible, "leaving comes back to the local network page")
	check(screen.back_button.is_visible_in_tree(), "with its return button")
	screen.close()
	other.leave()
	await _frames(3)


func _check_host_and_guest() -> void:
	var screen: TBw2LinkScreen = _open(CGEAR_SCENE)
	await _frames(2)
	screen.lan_button.pressed.emit()
	await _frames(2)
	screen.host_row.pressed.emit()
	var hosting: bool = await _wait_until(func() -> bool: return screen._online())
	check(hosting, "open a room hosts it")
	check(screen.online_page.visible and screen.players.get_child_count() == 1, "the room page with this game alone")
	var other: TesseraNetwork = _network(other_map)
	other.player_name = "Rosa"
	other.port = _network(screen_map).port
	check_eq(other.join_enet("127.0.0.1"), OK, "the other game joins by address")
	var both: bool = await _wait_until(func() -> bool: return screen.players.get_child_count() == 2)
	check(both, "the room page lists the guest")
	var names: PackedStringArray = PackedStringArray()
	for child: Node in screen.players.get_children():
		names.append((child as TBw2LinkRow).name_label.text)
	check(names.has("Nate") and names.has("Rosa"), "both players by name (%s)" % ", ".join(names))
	screen.close()
	await _frames(2)
	check(_network(screen_map).is_online(), "closing the screen keeps the room open")
	other.leave()
	_network(screen_map).leave()
	await _frames(3)


## Each action and the sound it plays (`TAudio.last_ui`), by touch (the row's `pressed`) and by pad.
func _check_sounds() -> void:
	var screen: TBw2LinkScreen = _open(CGEAR_SCENE)
	await _frames(1)
	check_eq(TAudio.last_ui(), screen.open_sound, "opening plays its sound (the C-Gear's SEQ_SE_MSCL_07)")
	check(screen.open_sound != null and screen.close_sound != null and screen.section_sound != null and screen.button_sound != null
		and screen.back_sound != null and screen.refuse_sound != null and screen.linked_sound != null
		and screen.player_left_sound != null and screen.move_sound != null, "the scene gives every sound")
	await _wait_until(func() -> bool: return not screen.is_sliding())
	screen.select_item(screen.lan_button)
	await _pad(TPad.DPAD_RIGHT)
	check(screen.selected_item() != screen.lan_button and TAudio.last_ui() == screen.move_sound, "moving the cursor")
	screen.lan_button.pressed.emit()
	await _frames(2)
	check_eq(TAudio.last_ui(), screen.section_sound, "touching a hub button: SEQ_SE_DECIDE3")
	screen.back_button.pressed.emit()
	await _frames(2)
	check_eq(TAudio.last_ui(), screen.back_sound, "touching the return button: SEQ_SE_SYS_70")
	screen.select_item(screen.lan_button)
	await _pad(TPad.A)
	await _frames(2)
	check(screen.lan_page.visible and TAudio.last_ui() == screen.section_sound, "A on a hub button sounds the same")
	await _pad(TPad.B)
	await _frames(2)
	check(screen.hub_page.visible and TAudio.last_ui() == screen.back_sound, "B back to the hub too")
	screen.internet_button.pressed.emit()
	await _frames(2)
	if not screen.network.webrtc_available():
		screen.code_button.pressed.emit()
		await _frames(2)
		check(TAudio.last_ui() == screen.refuse_sound and TGameScreens.top() == screen, "an unavailable row only refuses: SEQ_SE_SYS_100")
		screen.select_item(screen.internet_host_row)
		await _pad(TPad.A)
		await _frames(2)
		check(TAudio.last_ui() == screen.refuse_sound and not screen._busy, "by pad too")
	screen.back_button.pressed.emit()
	await _frames(2)
	screen.lan_button.pressed.emit()
	await _frames(2)
	screen.host_row.pressed.emit()
	var hosting: bool = await _wait_until(func() -> bool: return screen._online())
	check(hosting and TAudio.last_ui() == screen.linked_sound, "the room opened: SEQ_SE_FLD_124")
	var other: TesseraNetwork = _network(other_map)
	other.player_name = "Rosa"
	other.port = _network(screen_map).port
	other.join_enet("127.0.0.1")
	var both: bool = await _wait_until(func() -> bool: return screen.players.get_child_count() == 2)
	check(both and TAudio.last_ui() == screen.linked_sound, "a player comes in: SEQ_SE_FLD_124")
	other.leave()
	var gone: bool = await _wait_until(func() -> bool: return screen.players.get_child_count() == 1)
	check(gone and TAudio.last_ui() == screen.player_left_sound, "a player goes: SEQ_SE_SYS_70")
	screen.leave_button.pressed.emit()
	await _frames(3)
	check(not screen._online(), "left the room")
	check_eq(TAudio.last_ui(), screen.back_sound, "leaving the room: SEQ_SE_SYS_70")
	var port: int = screen.network.port
	screen.network.port = 1
	screen._join("127.0.0.1", "nobody")
	var failed: bool = await _wait_until(func() -> bool: return not screen._busy)
	check(failed and TAudio.last_ui() == screen.refuse_sound, "a join that fails: SEQ_SE_SYS_100")
	screen.network.port = port
	screen.network.leave()
	await _frames(3)
	screen.join_button.pressed.emit()
	await _frames(5)
	var keyboard: TNameInputScreen = TGameScreens.top() as TNameInputScreen
	check(keyboard != null and keyboard.sound_player != null, "the address keyboard has its own sounds")
	if keyboard != null and keyboard.sound_player != null:
		keyboard.type_character("1")
		check_eq(keyboard.sound_player.stream, keyboard.sound_type, "the keyboard: each key")
		keyboard.delete_last()
		check_eq(keyboard.sound_player.stream, keyboard.sound_delete, "delete")
		keyboard.type_character("1")
		keyboard.confirm()
		check_eq(keyboard.sound_player.stream, keyboard.sound_accept, "OK")
		await _frames(5)
		screen.network.leave()
	await _frames(3)
	TGameScreens.close_all()
	await _frames(3)


## While the C-Gear is open the field stands still: no one on the map decides a step, no wild
## Pokémon comes out or goes, no encounter starts.
func _check_pause() -> void:
	var world: TWorld = screen_map.world
	var walker: TActor = TActor.new()
	walker.cell = Vector2i(3, 2)
	var counter: CountingController = CountingController.new()
	walker.controller = counter
	world.add_actor(walker)
	var wild: TBw2WildOverworld = TBw2WildOverworld.new()
	wild.map = screen_map
	await _frames(4)
	check(counter.updates > 0, "on the field a person's controller runs")
	var player: TesseraPlayer = TBw2Encounters.local_player(screen_map)
	var screen: TBw2LinkScreen = _open(CGEAR_SCENE)
	check(screen.pauses_field and TGameScreens.field_paused(), "the C-Gear freezes the field")
	await physics_frame
	var before: int = counter.updates
	var wild_ticks: int = wild.ticks
	for i: int in 10:
		await physics_frame
		wild.tick()
	check_eq(counter.updates, before, "no one on the map decides a step meanwhile")
	check_eq(wild.ticks, wild_ticks, "no wild Pokémon comes out or goes")
	check(player != null and TBw2Encounters.is_blocked(player), "no encounter can start")
	screen.close()
	await _frames(3)
	check(not TGameScreens.field_paused(), "closed, the field goes on")
	await physics_frame
	await physics_frame
	check(counter.updates > before, "the people move again")
	wild.tick()
	check(wild.ticks > wild_ticks, "and the wild Pokémon too")
	world.remove_actor(walker.id)
	wild.free()
	await _frames(2)


class CountingController extends TController:
	var updates: int = 0

	func update(_world: TWorld, _actor: TActor) -> void:
		updates += 1


func _check_shortcut() -> void:
	TGameScreens.register(TBw2LinkScreen.SCREEN_ID, CGEAR_SCENE)
	var shortcut: TBw2LinkShortcut = TBw2LinkShortcut.new()
	var button: Button = Button.new()
	shortcut.add_child(button)
	shortcut.button = button
	root.add_child(shortcut)
	await _frames(20)
	check(shortcut.can_open() and button.visible, "on a map with a network the shortcut's button shows")
	await _pad(TPad.L)
	await _frames(5)
	var screen: TBw2LinkScreen = TGameScreens.top() as TBw2LinkScreen
	check(screen != null and screen.hub_page.visible, "L opens the C-Gear on its hub")
	check(button.visible, "the button stays while it is open")
	await _pad(TPad.B)
	var closed: bool = await _wait_until(func() -> bool: return not TGameScreens.any_open())
	check(closed, "B on the hub goes back to the map")
	await _frames(10)
	button.pressed.emit()
	await _frames(5)
	screen = TGameScreens.top() as TBw2LinkScreen
	check(screen != null, "the button opens it")
	await _frames(20)
	var close_sound: AudioStream = screen.close_sound if screen != null else null
	button.pressed.emit()
	check(screen != null and screen._leaving and close_sound != null and TAudio.last_ui() == close_sound,
		"the button again closes it, with its sound")
	closed = await _wait_until(func() -> bool: return not TGameScreens.any_open())
	check(closed, "back on the map")
	await _frames(10)
	await _pad(TPad.L)
	await _frames(20)
	check(TGameScreens.top() is TBw2LinkScreen, "L opens it")
	await _pad(TPad.L)
	closed = await _wait_until(func() -> bool: return not TGameScreens.any_open())
	check(closed, "and L again closes it")
	await _frames(10)
	shortcut.required_flag = &"FLAG_TEST_CGEAR"
	check(not shortcut.can_open(), "without the required flag it does not open")
	TSave.state().set_flag(&"FLAG_TEST_CGEAR")
	check(shortcut.can_open(), "with it, it does")
	TSave.state().forget_flag(&"FLAG_TEST_CGEAR")
	var old_map: Node = current_scene
	current_scene = null
	check(not shortcut.can_open(), "not without a map")
	current_scene = old_map
	shortcut.queue_free()
	await _frames(2)


func _pad(id: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(id)
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(3)
	var release: InputEventAction = InputEventAction.new()
	release.action = TPad.action(id)
	Input.parse_input_event(release)
	await _frames(2)


func _open(path: String) -> TBw2LinkScreen:
	var screen: TBw2LinkScreen = (load(path) as PackedScene).instantiate() as TBw2LinkScreen
	TGameScreens.push(self, screen, TBw2LinkScreen.SCREEN_ID, {})
	return screen


func _network(map: TesseraMap) -> TesseraNetwork:
	return map.get_node("Network") as TesseraNetwork


func _make_map(port: int) -> TesseraMap:
	var map: TesseraMap = TesseraMap.new()
	map.name = "Town"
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
	player.position = Vector2(24, 32)
	actors.add_child(player)
	var net: TesseraNetwork = TesseraNetwork.new()
	net.name = "Network"
	net.command_line = false
	net.use_upnp = false
	net.game_id = GAME
	net.port = port
	map.add_child(net)
	return map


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


func _wait_until(done: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + TIMEOUT_MS
	while Time.get_ticks_msec() < deadline:
		await physics_frame
		if done.call():
			return true
	return false


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame
