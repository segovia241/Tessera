extends TTest
## The connection screen (`TBw2LinkScreen`, screen `link`): the module's own scene, one offline page,
## and Kuronia's C-Gear scene with its hub (`hub_page`): the section buttons, B going back to the
## hub, a room found on the local network joined from the list, a room opened and a second game
## joining it, the room page with both players, leaving it. Both games run in this process, each on
## a map with its own `TesseraNetwork`; the screen's map is the current scene.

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
	var codes: bool = screen.network.webrtc_available()
	check_eq(screen.internet_button.disabled, not codes, "internet only with the WebRTC plugin")
	check_eq(screen.items.has(screen.internet_button), codes, "a disabled button is skipped by the cursor")
	check(screen.items.has(screen.lan_button) and screen.items.has(screen.join_button) and screen.items.has(screen.hub_close_button),
		"local network, address and power on the hub")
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
	screen.join_button.pressed.emit()
	await _frames(5)
	check(TGameScreens.top() != null and TGameScreens.top().screen_id == TNameInputScreen.SCREEN_ID, "the address button asks for the address")
	TGameScreens.top().close(null)
	await _frames(3)
	check(TGameScreens.top() == screen and screen.hub_page.visible, "cancelling it comes back to the hub")
	screen.hub_close_button.pressed.emit()
	await _frames(2)
	check(not TGameScreens.any_open(), "the power button closes the screen")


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
	var joined: bool = await _wait_until(func() -> bool: return screen._online() and screen.players.get_child_count() == 2)
	check(joined, "pressing it joins the room")
	check(screen.online_page.visible and not screen.lan_page.visible, "the room page shows")
	check(screen.room_name_label.text.contains("Rosa"), "with the host's room name")
	check(screen.online_icons.all(func(icon: CanvasItem) -> bool: return icon.visible), "the signal icons show connected")
	check(screen.items.has(screen.leave_button), "leave is on the room page")
	screen.leave_button.pressed.emit()
	await _frames(3)
	check(not screen._online() and screen.lan_page.visible, "leaving comes back to the local network page")
	check(screen.offline_icons.all(func(icon: CanvasItem) -> bool: return icon.visible), "the signal icons show not connected")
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
