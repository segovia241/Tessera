class_name TBw2LinkScreen
extends TCursorScreen
## The connection screen (screen and menu entry `link`, **Connect** in the start menu while the map
## has a `TesseraNetwork`): open a room, join one found on the local network, or join one by its
## address, and see who is in the room. Black 2 / White 2 connect through the C-Gear and the Union
## Room; this screen is Tessera's own, drawn with the Options screen's art.
##
## - Offline (`offline_page`): **Open a room** (`host_row`) hosts with ENet on the network's port,
##   which then announces the room on the local network (`TesseraNetwork.announce_on_lan`). Under
##   it, the rooms found on the local network (`TNetLanBeacon`), one `room_row_scene` each,
##   refreshed as they come and go; `searching_label` shows while there is none. **Address**
##   (`address_button`) asks for the host's address with the text entry (`name_input`, the page
##   with digits) and joins it: a local address, or a public one when the host's router opened the
##   port (UPnP).
## - Over the internet, working only when the game has the `webrtc-native` plugin
##   (`TesseraNetwork.webrtc_available`; without it the rows hide, or show unavailable with
##   `codes_unavailable` saying why): **Open an internet room** (`internet_host_row`) hosts a
##   room with a short code (`TesseraNetwork.host_room`), shown in the room for the host to tell
##   friends. A friend presses **Code** (`code_button`), types it with the text entry
##   (`code_page`) and joins (`TesseraNetwork.join_room`); nothing else is copied or sent by hand.
## - In a room (`online_page`): the room's name, how others join it (the room code; or the host's
##   local address, and its public one when UPnP opened the port; or the address joined), and the players
##   (`player_row_scene`), the host and this game marked. **Leave** (`leave_button`) closes the room
##   or leaves it; while a room is being joined it cancels.
##
## - A hub (optional, `hub_page`): offline, the screen opens on a page of section buttons instead of
##   the offline page, as the C-Gear's main screen does. `lan_button` opens `lan_page` (open a room,
##   the rooms found), `internet_button` opens `internet_page` (open an internet room, Code; without
##   the WebRTC plugin the button is unavailable, unless `codes_unavailable` explains it on the page)
##   and `join_button` asks for an address at once.
##   B and `back_button` go back from a section to the hub, and close the screen from the hub. Each
##   button of `TBw2LinkRow` may carry a `hint`, shown while it is selected. Without `hub_page` the
##   screen is one offline page, as before.
##
## - A panel (optional, `panel`): the screen is a panel over the map rather than a whole screen. It
##   slides in from `slide_offset` (its own place in the scene plus the offset) in `slide_time` seconds,
##   easing out, and slides back the same way before the screen closes (`leave`).
##
## Every row that cannot be used now (`TBw2LinkRow.set_enabled`) stays where the cursor and a touch
## reach it, dimmed, and pressing it plays `refuse_sound` (the C-Gear's refusal, SEQ_SE_SYS_100).
## While in a room, or while a room is being opened or joined, `back_button` hides: `leave_button`
## is then the one way back.
##
## Sounds, all exported (pokebw2's own, `tools/pokebw2/import_ui_sounds.py`): `open_sound` and
## `close_sound` when the panel slides in and out, `move_sound` for the cursor, `section_sound` when a
## hub button opens its section or the address entry, `button_sound` for a section's buttons,
## `back_sound` back to the hub and on leaving a room, `refuse_sound` for a row that cannot be used
## and a failure, `linked_sound` when a room opens, is joined or a player comes in, `player_left_sound`
## when one goes. `choose_sound` is left empty: each row has its own.
##
## A list (`rooms`, `players`) put inside a `ScrollContainer` scrolls to keep the selected row in view.
##
## The field is frozen while it is open (`pauses_field`): no battle or event starts behind it.
##
## Before hosting or joining, the network takes the save's player name and the player's sprite
## sheet, so the others see this player's name and look. While a room is opening or being joined
## the hint shows it, and a failure shows its reason there. `online_icons` show while in a room and
## `offline_icons` while not.

const SCREEN_ID: StringName = &"link"

@export_group("Pages")
@export var offline_page: CanvasItem
@export var online_page: CanvasItem
@export_group("Offline")
@export var host_row: TBw2LinkRow
## Where one `room_row_scene` per room found is added; what the scene holds there is a sample.
@export var rooms: Container
@export var room_row_scene: PackedScene
@export var searching_label: CanvasItem
@export var address_button: TBw2LinkRow
@export var internet_host_row: TBw2LinkRow
@export var code_button: TBw2LinkRow
## Shown instead of hiding `internet_host_row` and `code_button` when the game lacks the WebRTC
## plugin: they stay, disabled, and this says why (the plugin's folder is missing). Empty: they hide.
@export var codes_unavailable: CanvasItem
@export_group("Online")
@export var room_name_label: Label
@export var address_label: Label
## Where one `player_row_scene` per player is added; what the scene holds there is a sample.
@export var players: Container
@export var player_row_scene: PackedScene
@export var leave_button: TBw2LinkRow
@export_group("Hub")
## The page of section buttons the screen opens on while offline. Empty: no hub.
@export var hub_page: CanvasItem
@export var lan_button: TBw2LinkRow
@export var lan_page: CanvasItem
@export var internet_button: TBw2LinkRow
@export var internet_page: CanvasItem
## Asks for the host's address with the text entry, as `address_button` does.
@export var join_button: TBw2LinkRow
## Closes the screen from the hub (the C-Gear's power button).
@export var hub_close_button: TBw2LinkRow
## Shown with every page but the hub: what the sections and the room page share (their backdrop,
## header and `back_button`).
@export var menu_frame: CanvasItem
@export_group("Panel")
## The panel that slides in over the map; empty: the screen shows at once, without sliding.
@export var panel: Control
## Where the panel starts from, from its place in the scene: (its width, 0) slides it in toward the
## left from the right edge.
@export var slide_offset: Vector2 = Vector2(400, 0)
@export var slide_time: float = 0.25
@export_group("Sounds")
@export var section_sound: AudioStream
@export var button_sound: AudioStream
@export var back_sound: AudioStream
@export var refuse_sound: AudioStream
@export var linked_sound: AudioStream
@export var player_left_sound: AudioStream
@export_group("Bar")
@export var back_button: TBw2LinkRow
@export var hint_label: Label
## Shown while in a room, and while not: the signal icons, one on each page that has one.
@export var online_icons: Array[CanvasItem] = []
@export var offline_icons: Array[CanvasItem] = []
@export_group("")
## The most characters an address may have (an IPv6 address is up to 45).
@export var address_length: int = 45
## The text entry page offered for the address: the one with digits and the dot.
@export var address_page: StringName = &"upper"
## The text entry page offered for a room code: capital letters and digits.
@export var code_page: StringName = &"upper"

var network: TesseraNetwork = null
var beacon: TNetLanBeacon = TNetLanBeacon.new()

var _hint_text: String = ""
var _busy: bool = false
var _room_rows: Dictionary[TBw2LinkRow, TNetLanBeacon.Room] = {}
var _joined_changed: Callable = Callable()
var _left_changed: Callable = Callable()
var _public_address: String = ""
var _by_code: bool = false
var _section: CanvasItem = null
var _leaving: bool = false
var _tween: Tween = null
var _panel_place: Vector2 = Vector2.ZERO


func _init() -> void:
	pauses_field = true


## The map's network, or null when the map has none.
static func current_network() -> TesseraNetwork:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var scene: Node = tree.current_scene if tree != null else null
	if scene == null:
		return null
	return TesseraNameTags.find_network(scene)


## Whether the start menu shows the entry: the map has a network.
static func available() -> bool:
	return current_network() != null


func _opened() -> void:
	network = current_network()
	if hint_label != null:
		_hint_text = hint_label.text
	_clear(rooms)
	_clear(players)
	_connect_button(host_row, _host)
	_connect_button(internet_host_row, _host_internet)
	_connect_button(address_button, _ask_address)
	_connect_button(code_button, _ask_code)
	_connect_button(leave_button, _leave)
	_connect_button(back_button, _back)
	_connect_button(lan_button, _open_section.bind(lan_page))
	_connect_button(internet_button, _open_section.bind(internet_page))
	_connect_button(join_button, _ask_address)
	_connect_button(hub_close_button, leave)
	_slide_in()
	beacon.rooms_changed.connect(_refresh_rooms)
	if network != null:
		network.session_started.connect(_on_started)
		network.session_failed.connect(_on_failed)
		network.session_ended.connect(_on_ended)
		_joined_changed = _on_player_joined.unbind(2)
		_left_changed = _on_player_left.unbind(1)
		network.player_joined.connect(_joined_changed)
		network.player_left.connect(_left_changed)
		network.upnp_finished.connect(_on_upnp_finished)
		_by_code = network.transport is TNetWebRtcTransport
	_show_page()


func _closing() -> void:
	beacon.close()
	if network == null or not is_instance_valid(network):
		return
	for pair: Array in [[network.session_started, _on_started], [network.session_failed, _on_failed],
			[network.session_ended, _on_ended], [network.player_joined, _joined_changed], [network.player_left, _left_changed],
			[network.upnp_finished, _on_upnp_finished]]:
		var sig: Signal = pair[0]
		var callable: Callable = pair[1]
		if callable.is_valid() and sig.is_connected(callable):
			sig.disconnect(callable)


func _process(delta: float) -> void:
	super._process(delta)
	beacon.poll()


func _connect_button(button: TBw2LinkRow, action: Callable) -> void:
	if button != null and not button.pressed.is_connected(_on_row_pressed):
		button.pressed.connect(_on_row_pressed.bind(button, action))


## Every row's press: an unavailable one only sounds its refusal; the others sound theirs (a hub
## button its section, back and leave theirs, the rest `button_sound`) and do what they do.
func _on_row_pressed(button: TBw2LinkRow, action: Callable) -> void:
	if _leaving:
		return
	if button.unavailable:
		TAudio.play_ui(refuse_sound)
		return
	if button == back_button or button == leave_button or button == hub_close_button:
		TAudio.play_ui(back_sound)
	elif button == lan_button or button == internet_button or button == join_button:
		TAudio.play_ui(section_sound)
	else:
		TAudio.play_ui(button_sound)
	action.call()


func _clear(container: Container) -> void:
	if container == null:
		return
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _online() -> bool:
	return network != null and is_instance_valid(network) and network.is_online()


## Shows the page of the current state and sets the items the cursor goes through.
func _show_page() -> void:
	var online: bool = _online()
	var on_hub: bool = hub_page != null and _section == null
	if offline_page != null:
		offline_page.visible = not online and not on_hub
	if online_page != null:
		online_page.visible = online
	if hub_page != null:
		hub_page.visible = not online and on_hub
	for page: CanvasItem in [lan_page, internet_page]:
		if page != null:
			page.visible = not online and _section == page
	if menu_frame != null:
		menu_frame.visible = online or not on_hub
	for icon: CanvasItem in online_icons:
		if icon != null:
			icon.visible = online
	for icon: CanvasItem in offline_icons:
		if icon != null:
			icon.visible = not online
	var codes: bool = network != null and network.webrtc_available()
	var explained: bool = codes_unavailable != null
	if codes_unavailable != null:
		codes_unavailable.visible = not codes
	if internet_button != null:
		internet_button.set_enabled(codes or explained)
	if back_button != null and leave_button != null:
		back_button.visible = not online and not _busy
	if address_button != null:
		address_button.visible = not online and not _busy
	if code_button != null:
		code_button.visible = (codes or explained) and not online and not _busy
		code_button.set_enabled(codes)
	if internet_host_row != null:
		internet_host_row.visible = codes or explained
		internet_host_row.set_enabled(codes)
	if leave_button != null:
		leave_button.visible = online or _busy
		leave_button.set_texts(tr(&"LINK_MENU_LEAVE") if online else tr(&"LINK_MENU_CANCEL"), "")
	if online:
		beacon.stop_listening()
		_fill_room()
	else:
		if not beacon.is_listening() and network != null:
			if not _busy and beacon.listen(_game_id()) != OK:
				_set_hint(tr(&"LINK_MENU_LISTEN_FAILED"))
		_refresh_rooms()
	_set_items_for_page()


func _game_id() -> String:
	if network != null and not network.game_id.is_empty():
		return network.game_id
	return String(ProjectSettings.get_setting("application/config/name", "tessera"))


func _set_items_for_page() -> void:
	var list: Array[Control] = []
	if _online():
		_add_item(list, leave_button)
	elif hub_page != null and _section == null:
		_add_item(list, lan_button)
		_add_item(list, internet_button)
		_add_item(list, join_button)
		_add_item(list, leave_button)
		_add_item(list, hub_close_button)
	else:
		_add_item(list, host_row)
		_add_item(list, internet_host_row)
		for row: TBw2LinkRow in _room_rows:
			_add_item(list, row)
		_add_item(list, code_button)
		_add_item(list, address_button)
		_add_item(list, leave_button)
	_add_item(list, back_button)
	var shown_list: Container = players if _online() else rooms
	if shown_list != null and shown_list.get_parent() is ScrollContainer:
		scroll = shown_list.get_parent() as ScrollContainer
	var keep: Control = selected_item()
	for item: Control in items:
		if is_instance_valid(item):
			_item_selected(item, false)
	set_items(list, maxi(0, list.find(keep)))
	_item_selected(selected_item(), true)


func _add_item(list: Array[Control], item: Control) -> void:
	if item == null:
		return
	if item.is_visible_in_tree() if item.is_inside_tree() else item.visible:
		list.append(item)


func _item_selected(item: Control, on: bool) -> void:
	var row: TBw2LinkRow = item as TBw2LinkRow
	if row == null:
		return
	row.set_selected(on)
	if on and not _busy and hub_page != null:
		_set_hint(tr(row.hint) if not row.hint.is_empty() else _hint_text)


## Opens a section of the hub (`lan_page`, `internet_page`).
func _open_section(page: CanvasItem) -> void:
	if page == null or _busy or _online():
		return
	_section = page
	_show_page()
	select(0)


## B or `back_button`: from a section back to the hub, otherwise the screen closes.
func _back() -> void:
	if _section != null and not _online() and not _busy:
		var from: CanvasItem = _section
		_section = null
		_show_page()
		var button: TBw2LinkRow = lan_button if from == lan_page else internet_button
		select_item(button)
		return
	leave()


func _action(action_name: StringName) -> bool:
	if _leaving:
		return true
	if action_name == &"cancel":
		if _section != null and not _online() and not _busy:
			TAudio.play_ui(back_sound)
			_back()
		else:
			leave()
		return true
	return super._action(action_name)


## Slides the panel out (`close_sound` as it starts), then closes the screen. B on the hub, the
## field button again, the hub's close button.
func leave() -> void:
	if _leaving or is_closing:
		return
	_leaving = true
	TAudio.play_ui(close_sound)
	var sound: AudioStream = close_sound
	close_sound = null
	if panel == null or slide_time <= 0.0 or not is_inside_tree():
		close()
		close_sound = sound
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(panel, "position", _panel_place + slide_offset, slide_time) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await _tween.finished
	close()
	close_sound = sound


## Whether the panel is sliding in or out.
func is_sliding() -> bool:
	return _tween != null and _tween.is_running()


func _slide_in() -> void:
	if panel == null:
		return
	_panel_place = panel.position
	if slide_time <= 0.0:
		return
	panel.position = _panel_place + slide_offset
	_tween = create_tween()
	_tween.tween_property(panel, "position", _panel_place, slide_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _shows_cursor(_item: Control) -> bool:
	return false


func _refresh_rooms() -> void:
	if rooms == null or room_row_scene == null or _online():
		return
	var heard: Array[TNetLanBeacon.Room] = beacon.rooms
	for row: TBw2LinkRow in _room_rows.keys():
		if not heard.has(_room_rows[row]):
			_room_rows.erase(row)
			rooms.remove_child(row)
			row.queue_free()
	for room: TNetLanBeacon.Room in heard:
		var row: TBw2LinkRow = null
		for known: TBw2LinkRow in _room_rows:
			if _room_rows[known] == room:
				row = known
		if row == null:
			row = room_row_scene.instantiate() as TBw2LinkRow
			_room_rows[row] = room
			rooms.add_child(row)
			row.pressed.connect(_on_row_pressed.bind(row, _join_room.bind(row)))
		row.set_texts(tr(&"LINK_MENU_ROOM_OF").format({"name": room.name}), "%d/%d" % [room.players, room.max_players])
	if searching_label != null:
		searching_label.visible = _room_rows.is_empty()
	if is_inside_tree():
		_set_items_for_page()


func _fill_room() -> void:
	var host_name: String = network.player_display_name(TNetSession.AUTHORITY)
	if room_name_label != null:
		room_name_label.text = tr(&"LINK_MENU_ROOM_OF").format({"name": host_name})
	if address_label != null:
		var address: String = network.joined_address
		if network.is_host():
			address = network.lan_address()
		var text: String = tr(&"LINK_MENU_ADDRESS_IS").format({"address": address}) if not address.is_empty() else ""
		if _by_code:
			text = tr(&"LINK_MENU_ROOM_CODE_IS").format({"code": network.room_code})
		elif network.is_host() and not _public_address.is_empty():
			text += "   " + tr(&"LINK_MENU_INTERNET_IS").format({"address": _public_address})
		address_label.text = text
	if players == null or player_row_scene == null:
		return
	_clear(players)
	var everyone: Dictionary[int, String] = network.session.players()
	var peers: Array[int] = everyone.keys()
	peers.sort()
	for peer: int in peers:
		var row: TBw2LinkRow = player_row_scene.instantiate() as TBw2LinkRow
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tag: String = ""
		if peer == TNetSession.AUTHORITY:
			tag = tr(&"LINK_MENU_HOST_TAG")
		elif peer == network.local_peer_id():
			tag = tr(&"LINK_MENU_YOU_TAG")
		row.set_texts(everyone[peer], tag)
		players.add_child(row)


## Gives the network this player's name and look before hosting or joining.
func _identify() -> void:
	var save: TGameState = TSave.state()
	if save != null and not save.player_name.strip_edges().is_empty():
		network.player_name = save.player_name.strip_edges()
	var sheet: Texture2D = TNameInput.player_sheet()
	if sheet != null and not sheet.resource_path.is_empty():
		network.player_appearance = sheet.resource_path


func _host() -> void:
	_open_room(false)


func _host_internet() -> void:
	_open_room(true)


func _open_room(by_code: bool) -> void:
	if network == null or _busy or _online():
		return
	_identify()
	beacon.stop_listening()
	_busy = true
	_by_code = by_code
	_public_address = ""
	_set_hint(tr(&"LINK_MENU_OPENING"))
	if (network.host_room() if by_code else network.host_enet()) != OK:
		_busy = false
		TAudio.play_ui(refuse_sound)
		_set_hint(tr(&"LINK_MENU_HOST_FAILED"))
		_show_page()


## Asks for a room code with the text entry and joins that internet room.
func _ask_code() -> void:
	if network == null or _busy or _online():
		return
	var entry: TGameScreen = open(TNameInputScreen.SCREEN_ID, {"prompt": "LINK_MENU_CODE_PROMPT",
		"max_length": TNetRoomSignaling.CODE_LENGTH, "pages": [code_page], "allow_cancel": true, "max_digits": 0})
	if entry == null:
		return
	var written: Variant = await entry.closed
	if written == null or not is_inside_tree():
		return
	var code: String = TNetRoomSignaling.normalize(str(written))
	if code.is_empty():
		TAudio.play_ui(refuse_sound)
		_set_hint(tr(&"LINK_MENU_BAD_CODE"))
		return
	_identify()
	beacon.stop_listening()
	_busy = true
	_by_code = true
	_set_hint(tr(&"LINK_MENU_LOOKING_FOR").format({"code": code}))
	if network.join_room(code) != OK:
		_busy = false
		TAudio.play_ui(refuse_sound)
		_set_hint(tr(&"LINK_MENU_JOIN_FAILED"))
	_show_page()


func _on_upnp_finished(mapped: bool, public_address: String, _message: String) -> void:
	_public_address = public_address if mapped else ""
	if _online():
		_fill_room()


func _join_room(row: TBw2LinkRow) -> void:
	var room: TNetLanBeacon.Room = _room_rows.get(row)
	if room == null:
		return
	network.port = room.port
	_join(room.address, room.name)


func _join(address: String, shown: String) -> void:
	if network == null or _busy or _online() or address.is_empty():
		return
	_identify()
	_busy = true
	_by_code = false
	_set_hint(tr(&"LINK_MENU_CONNECTING").format({"name": shown}))
	if network.join_enet(address) != OK:
		_busy = false
		TAudio.play_ui(refuse_sound)
		_set_hint(tr(&"LINK_MENU_JOIN_FAILED"))
	_show_page()


func _ask_address() -> void:
	if network == null or _busy:
		return
	var entry: TGameScreen = open(TNameInputScreen.SCREEN_ID, {"prompt": "LINK_MENU_ADDRESS_PROMPT",
		"max_length": address_length, "pages": [address_page], "allow_cancel": true, "max_digits": 0})
	if entry == null:
		return
	var written: Variant = await entry.closed
	var address: String = str(written).strip_edges() if written != null else ""
	if address.is_empty() or not is_inside_tree():
		return
	network.port = TNetEnetTransport.DEFAULT_PORT
	_join(address, address)


func _leave() -> void:
	if network == null:
		return
	network.leave()
	_busy = false
	_set_hint(_hint_text)
	_show_page()


func _set_hint(text: String) -> void:
	if hint_label != null:
		hint_label.text = text


func _on_started() -> void:
	TAudio.play_ui(linked_sound)
	_busy = false
	_set_hint(_hint_text)
	_show_page()


func _on_failed(reason: String) -> void:
	TAudio.play_ui(refuse_sound)
	_busy = false
	_set_hint(_sentence(reason))
	_show_page()


## `reason` is the text shown; the reason's key is the network's `last_reason`.
func _on_ended(reason: String) -> void:
	var left: bool = network != null and network.last_reason == TNetSession.REASON_LEFT
	if not left:
		TAudio.play_ui(refuse_sound)
	_busy = false
	_set_hint(_hint_text if left else _sentence(reason))
	_show_page()


func _on_player_joined() -> void:
	if _online():
		TAudio.play_ui(linked_sound)
	_on_player_changed()


func _on_player_left() -> void:
	if _online():
		TAudio.play_ui(player_left_sound)
	_on_player_changed()


func _on_player_changed() -> void:
	if _online():
		_fill_room()


## A network reason (a lowercase phrase such as "could not connect") as a sentence of its own.
func _sentence(reason: String) -> String:
	var text: String = tr(reason)
	return text.left(1).to_upper() + text.substr(1) + ("" if text.ends_with(".") else ".")
