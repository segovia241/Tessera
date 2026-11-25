class_name TesseraMultiplayerMenu
extends CanvasLayer
## In-game menu to host or join a multiplayer session: player name, direct connections (address
## and port, with UPnP) and invite codes (WebRTC). A small button in the corner opens it, as does
## the toggle game action (the − button: Tab or M, or − / Back on a gamepad); Escape or Close
## hides it. While it is open the local player stands still. Place it anywhere in the map scene.

enum Mode { OFFLINE, HOST_DIRECT, JOIN_DIRECT, HOST_INVITE, JOIN_INVITE, ONLINE }

const CONFIG_PATH: String = "user://tessera_player.cfg"
const MAX_NAME_LENGTH: int = 24

## Network to control. Empty uses the first TesseraNetwork of the map.
@export var network: TesseraNetwork
## TGameInput action that opens and closes the menu (an Input Map action of that name works too).
@export var toggle_action: StringName = &"multiplayer_menu"
## Show the button that opens the menu (needed on touch screens).
@export var show_open_button: bool = true
## Smallest text size in pixels of the game's viewport.
@export_range(4, 64) var min_font_size: int = 8
## Remember the player's name between runs (in user://tessera_player.cfg).
@export var remember_name: bool = true

var metrics: TRuntimeTheme

var root_control: Control
var open_button: Button
var overlay: Control
var status_label: Label
var name_field: LineEdit
var port_field: LineEdit
var address_field: LineEdit
var host_button: Button
var join_button: Button
var invite_host_button: Button
var invite_join_button: Button
var webrtc_note: Label
var players_label: Label
var host_info_label: Label
var create_invite_button: Button
var out_title: Label
var out_field: LineEdit
var copy_button: Button
var in_title: Label
var in_field: LineEdit
var paste_button: Button
var submit_button: Button
var leave_button: Button
var close_button: Button

var _margin: MarginContainer
var _content_margin: MarginContainer
var _offline_box: VBoxContainer
var _online_box: VBoxContainer
var _invite_box: VBoxContainer
var _out_box: VBoxContainer
var _in_box: VBoxContainer
var _sized: Array[Control] = []
var _upnp_text: String = ""
var _status_is_error: bool = false
var _names: Dictionary[int, String] = {}
var _locked_controller: TPlayerController
var _previous_focus: Control
var _keyed: Array[Control] = []
var _keys: PackedStringArray = PackedStringArray()


func _init() -> void:
	layer = 20
	root_control = Control.new()
	root_control.name = "Root"
	root_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(root_control, false, Node.INTERNAL_MODE_FRONT)
	open_button = _keyed_button("MP_OPEN", &"")
	open_button.focus_mode = Control.FOCUS_NONE
	open_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	open_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	open_button.pressed.connect(open)
	root_control.add_child(open_button)
	overlay = Control.new()
	overlay.name = "Overlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	root_control.add_child(overlay)
	var scrim: ColorRect = ColorRect.new()
	scrim.color = TRuntimeTheme.SCRIM
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(scrim)
	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(_margin)
	var panel: PanelContainer = PanelContainer.new()
	_margin.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	panel.add_child(column)
	var header: HBoxContainer = HBoxContainer.new()
	column.add_child(header)
	var title: Label = _keyed_label("MP_TITLE", TRuntimeTheme.TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)
	close_button = _keyed_button("MP_CLOSE", &"")
	close_button.pressed.connect(close)
	header.add_child(close_button)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_content_margin = MarginContainer.new()
	_content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_content_margin)
	var content: VBoxContainer = VBoxContainer.new()
	_content_margin.add_child(content)
	status_label = _label("", &"")
	status_label.visible = false
	content.add_child(status_label)
	content.add_child(_keyed_label("MP_YOUR_NAME", TRuntimeTheme.HINT))
	name_field = _keyed_field("MP_NAME_PLACEHOLDER")
	name_field.max_length = MAX_NAME_LENGTH
	name_field.text_changed.connect(_on_name_changed)
	content.add_child(name_field)
	_build_offline(content)
	_build_online(content)


func _build_offline(content: VBoxContainer) -> void:
	_offline_box = VBoxContainer.new()
	content.add_child(_offline_box)
	_offline_box.add_child(_keyed_label("MP_DIRECT", TRuntimeTheme.SECTION))
	_offline_box.add_child(_keyed_label("MP_DIRECT_HINT", TRuntimeTheme.HINT))
	var port_row: HBoxContainer = HBoxContainer.new()
	_offline_box.add_child(port_row)
	var port_label: Label = _keyed_label("MP_PORT", &"")
	port_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	port_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	port_label.custom_minimum_size.x = 0
	port_row.add_child(port_label)
	port_field = _field(str(TNetEnetTransport.DEFAULT_PORT))
	port_field.max_length = 5
	port_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	port_row.add_child(port_field)
	host_button = _keyed_button("MP_HOST", TRuntimeTheme.PRIMARY)
	_ellipsis(host_button)
	host_button.pressed.connect(host_direct)
	_offline_box.add_child(host_button)
	address_field = _keyed_field("MP_ADDRESS_PLACEHOLDER")
	address_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	address_field.text_submitted.connect(func(_t: String) -> void: join_direct())
	_offline_box.add_child(address_field)
	join_button = _keyed_button("MP_JOIN", &"")
	_ellipsis(join_button)
	join_button.pressed.connect(join_direct)
	_offline_box.add_child(join_button)
	_offline_box.add_child(_keyed_label("MP_INVITES", TRuntimeTheme.SECTION))
	webrtc_note = _keyed_label("MP_WEBRTC_MISSING", TRuntimeTheme.HINT)
	_offline_box.add_child(webrtc_note)
	invite_host_button = _keyed_button("MP_HOST_INVITE", &"")
	_ellipsis(invite_host_button)
	invite_host_button.pressed.connect(host_invite)
	_offline_box.add_child(invite_host_button)
	invite_join_button = _keyed_button("MP_JOIN_INVITE", &"")
	_ellipsis(invite_join_button)
	invite_join_button.pressed.connect(join_invite)
	_offline_box.add_child(invite_join_button)


func _build_online(content: VBoxContainer) -> void:
	_online_box = VBoxContainer.new()
	content.add_child(_online_box)
	players_label = _label("", &"")
	_online_box.add_child(players_label)
	host_info_label = _label("", TRuntimeTheme.HINT)
	_online_box.add_child(host_info_label)
	_invite_box = VBoxContainer.new()
	_online_box.add_child(_invite_box)
	create_invite_button = _keyed_button("MP_CREATE_INVITE", TRuntimeTheme.PRIMARY)
	_ellipsis(create_invite_button)
	create_invite_button.pressed.connect(create_invite)
	_invite_box.add_child(create_invite_button)
	_out_box = VBoxContainer.new()
	_invite_box.add_child(_out_box)
	out_title = _label("", TRuntimeTheme.HINT)
	_out_box.add_child(out_title)
	out_field = _field("")
	out_field.editable = false
	out_field.select_all_on_focus = true
	_out_box.add_child(out_field)
	copy_button = _keyed_button("MP_COPY", TRuntimeTheme.PRIMARY)
	_ellipsis(copy_button)
	copy_button.pressed.connect(copy_code)
	_out_box.add_child(copy_button)
	_in_box = VBoxContainer.new()
	_invite_box.add_child(_in_box)
	in_title = _label("", TRuntimeTheme.HINT)
	_in_box.add_child(in_title)
	in_field = _keyed_field("MP_PASTE_PLACEHOLDER")
	in_field.text_submitted.connect(func(_t: String) -> void: submit_code())
	_in_box.add_child(in_field)
	var row: HBoxContainer = HBoxContainer.new()
	_in_box.add_child(row)
	paste_button = _keyed_button("MP_PASTE", &"")
	_ellipsis(paste_button)
	paste_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paste_button.pressed.connect(paste_code)
	row.add_child(paste_button)
	submit_button = _keyed_button("MP_SUBMIT", TRuntimeTheme.PRIMARY)
	_ellipsis(submit_button)
	submit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	submit_button.pressed.connect(submit_code)
	row.add_child(submit_button)
	leave_button = _button(tr("MP_LEAVE"), TRuntimeTheme.DANGER)
	_ellipsis(leave_button)
	leave_button.pressed.connect(leave)
	_online_box.add_child(leave_button)


func _ready() -> void:
	if network == null:
		network = TesseraNameTags.find_network(self)
	if remember_name:
		_load_name()
	if network != null:
		if name_field.text.is_empty():
			name_field.text = network.player_name
		port_field.text = str(network.port)
		network.status_changed.connect(_on_status_changed)
		network.session_started.connect(_on_session_started)
		network.session_ended.connect(_on_session_ended)
		network.session_failed.connect(_on_session_failed)
		network.player_joined.connect(_on_player_joined)
		network.player_left.connect(_on_player_left)
		network.upnp_finished.connect(_on_upnp_finished)
		network.invite_code_ready.connect(_on_invite_code_ready)
	_apply_name()
	get_viewport().size_changed.connect(_apply_metrics)
	root_control.resized.connect(_layout)
	_apply_metrics()
	refresh()


func _exit_tree() -> void:
	_unlock_player()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		retranslate()


func retranslate() -> void:
	for i: int in _keyed.size():
		var c: Control = _keyed[i]
		if c is Label:
			(c as Label).text = tr(_keys[i])
		elif c is Button:
			(c as Button).text = tr(_keys[i])
		elif c is LineEdit:
			(c as LineEdit).placeholder_text = tr(_keys[i])
	refresh()


func _is_left(_reason: String) -> bool:
	return network != null and network.last_reason == TNetSession.REASON_LEFT


func _input(event: InputEvent) -> void:
	if overlay.visible and not event.is_echo() and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if _is_toggle(event):
		toggle()
		get_viewport().set_input_as_handled()


func _is_toggle(event: InputEvent) -> bool:
	return TGameInput.is_event_pressed(toggle_action, event)


func is_open() -> bool:
	return overlay.visible


func open() -> void:
	if overlay.visible:
		return
	_previous_focus = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	overlay.visible = true
	open_button.visible = false
	_lock_player()
	refresh()


func close() -> void:
	if not overlay.visible:
		return
	overlay.visible = false
	open_button.visible = show_open_button
	if is_inside_tree():
		get_viewport().gui_release_focus()
		if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():
			_previous_focus.grab_focus()
	_previous_focus = null
	_unlock_player()


func toggle() -> void:
	if overlay.visible:
		close()
	else:
		open()


func mode() -> Mode:
	if network == null:
		return Mode.OFFLINE
	var t: TNetTransport = network.transport
	if t is TNetWebRtcTransport:
		return Mode.HOST_INVITE if (t as TNetWebRtcTransport).is_host else Mode.JOIN_INVITE
	if t is TNetEnetTransport:
		return Mode.HOST_DIRECT if network.is_host() else Mode.JOIN_DIRECT
	if network.is_online() or network.session.is_active():
		return Mode.ONLINE
	return Mode.OFFLINE


func status_text() -> String:
	return status_label.text


func status_is_error() -> bool:
	return _status_is_error


func host_direct() -> Error:
	if network == null:
		return ERR_UNCONFIGURED
	var p: int = _read_port()
	if p == 0:
		return ERR_INVALID_PARAMETER
	_before_start()
	var err: Error = network.host_enet(p)
	_after_start(err)
	return err


func join_direct() -> Error:
	if network == null:
		return ERR_UNCONFIGURED
	var address: String = address_field.text.strip_edges()
	if address.is_empty():
		_show_status(tr("MP_ENTER_ADDRESS"), true)
		return ERR_INVALID_PARAMETER
	var p: int = _read_port()
	if p == 0:
		return ERR_INVALID_PARAMETER
	_before_start()
	var err: Error = network.join_enet(address)
	_after_start(err)
	return err


func host_invite() -> Error:
	if network == null:
		return ERR_UNCONFIGURED
	_before_start()
	var err: Error = network.host_webrtc()
	_after_start(err)
	return err


func join_invite() -> Error:
	if network == null:
		return ERR_UNCONFIGURED
	_before_start()
	var err: Error = network.join_webrtc()
	_after_start(err)
	return err


func create_invite() -> void:
	if network == null:
		return
	out_field.text = ""
	if network.create_invite() == 0:
		_show_status(tr("MP_INVITE_FAILED"), true)
	refresh()


func copy_code() -> void:
	if out_field.text.is_empty():
		return
	DisplayServer.clipboard_set(out_field.text)
	_show_status(tr("MP_CODE_COPIED"), false)


func paste_code() -> void:
	var text: String = DisplayServer.clipboard_get().strip_edges()
	if text.is_empty():
		_show_status(tr("MP_CLIPBOARD_EMPTY"), true)
		return
	in_field.text = text


func submit_code() -> Error:
	if network == null:
		return ERR_UNCONFIGURED
	var code: String = in_field.text.strip_edges()
	if code.is_empty():
		_show_status(tr("MP_PASTE_FIRST"), true)
		return ERR_INVALID_PARAMETER
	var err: Error = network.submit_code(code)
	if err == OK:
		in_field.text = ""
	elif err == ERR_UNAVAILABLE:
		_show_status(tr("MP_START_INVITES_FIRST"), true)
	else:
		_mark_error(tr("MP_CODE_REFUSED").format({"error": error_string(err)}))
	refresh()
	return err


func leave() -> void:
	if network == null:
		return
	var was_active: bool = network.session.is_active()
	network.leave()
	if not was_active:
		_show_status(tr("MP_OFFLINE"), false)
	refresh()


func refresh() -> void:
	var m: Mode = mode()
	var busy: bool = m != Mode.OFFLINE
	var rtc: bool = network != null and network.webrtc_available()
	name_field.editable = not busy
	_offline_box.visible = not busy
	_online_box.visible = busy
	webrtc_note.visible = not rtc
	invite_host_button.visible = rtc
	invite_join_button.visible = rtc
	var online: bool = network != null and network.is_online()
	open_button.text = tr("MP_PLAYERS_BUTTON").format({"count": _player_count()}) if online else tr("MP_OPEN")
	leave_button.text = tr("MP_LEAVE") if online else tr("MP_CANCEL")
	players_label.visible = online
	players_label.text = _players_text() if online else ""
	host_info_label.visible = m == Mode.HOST_DIRECT
	host_info_label.text = _host_info() if m == Mode.HOST_DIRECT else ""
	var hosting_invites: bool = m == Mode.HOST_INVITE
	_invite_box.visible = hosting_invites or m == Mode.JOIN_INVITE
	create_invite_button.visible = hosting_invites
	_out_box.visible = _invite_box.visible and not out_field.text.is_empty()
	out_title.text = tr("MP_INVITE_TITLE") if hosting_invites else tr("MP_ANSWER_TITLE")
	in_title.text = tr("MP_PASTE_ANSWER") if hosting_invites else tr("MP_PASTE_INVITE")
	_in_box.visible = hosting_invites or (m == Mode.JOIN_INVITE and not online)
	_ensure_focus()


func _ensure_focus() -> void:
	if not overlay.visible or not is_inside_tree():
		return
	var owner_control: Control = get_viewport().gui_get_focus_owner()
	if owner_control != null and overlay.is_ancestor_of(owner_control) and owner_control.is_visible_in_tree():
		return
	for c: Control in [copy_button, create_invite_button, submit_button, host_button, leave_button, close_button]:
		if c.is_visible_in_tree():
			c.grab_focus()
			return


func _player_count() -> int:
	return maxi(1, network.session.players().size())


func _players_text() -> String:
	var ids: Array = network.session.players().keys()
	ids.sort()
	var local_id: int = network.local_peer_id()
	var names: PackedStringArray = PackedStringArray()
	for id: int in ids:
		var n: String = TesseraNameTags.display_name(network, id)
		names.append(tr("MP_YOU").format({"name": n}) if id == local_id else n)
	if names.is_empty():
		names.append(tr("MP_YOU").format({"name": network.player_name}))
	return tr("MP_PLAYERS_LIST").format({"count": names.size(), "names": ", ".join(names)})


func _host_info() -> String:
	var addresses: PackedStringArray = network.local_addresses()
	var lines: PackedStringArray = PackedStringArray()
	lines.append(tr("MP_HOST_PORT").format({"port": network.port}))
	lines.append(tr("MP_THIS_DEVICE").format({"addresses": ", ".join(addresses) if not addresses.is_empty() else tr("MP_NO_NETWORK")}))
	if not _upnp_text.is_empty():
		lines.append(_upnp_text)
	elif network.use_upnp:
		lines.append(tr("MP_ASKING_ROUTER"))
	else:
		lines.append(tr("MP_FORWARD_PORT").format({"port": network.port}))
	return "\n".join(lines)


func _read_port() -> int:
	var text: String = port_field.text.strip_edges()
	var p: int = text.to_int() if text.is_valid_int() else 0
	if p < 1024 or p > 65535:
		_show_status(tr("MP_BAD_PORT"), true)
		return 0
	network.port = p
	return p


func _before_start() -> void:
	_apply_name()
	if remember_name:
		_save_name()
	_show_status("", false)
	_upnp_text = ""
	out_field.text = ""
	in_field.text = ""
	_names.clear()


func _after_start(err: Error) -> void:
	if err != OK:
		_mark_error(tr("MP_START_FAILED").format({"error": error_string(err)}))
	refresh()


func _mark_error(fallback: String) -> void:
	_show_status(status_label.text if not status_label.text.is_empty() else fallback, true)


func _apply_name() -> void:
	if network == null:
		return
	var n: String = name_field.text.strip_edges()
	network.player_name = n if not n.is_empty() else tr("MP_NAME_PLACEHOLDER")


func _on_name_changed(_text: String) -> void:
	_apply_name()


func _load_name() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(CONFIG_PATH) == OK:
		name_field.text = String(cfg.get_value("player", "name", "")).left(MAX_NAME_LENGTH)


func _save_name() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(CONFIG_PATH)
	cfg.set_value("player", "name", network.player_name)
	cfg.save(CONFIG_PATH)


func _show_status(text: String, is_error: bool) -> void:
	_status_is_error = is_error
	status_label.text = _sentence(text)
	status_label.visible = not status_label.text.is_empty()
	status_label.theme_type_variation = TRuntimeTheme.ERROR if is_error else &""


static func _sentence(text: String) -> String:
	var s: String = text.strip_edges()
	if s.is_empty():
		return s
	s = s.left(1).to_upper() + s.substr(1)
	if not (s.ends_with(".") or s.ends_with("!") or s.ends_with("?")):
		s += "."
	return s


func _on_status_changed(text: String) -> void:
	_show_status(text, false)
	refresh()


func _on_session_started() -> void:
	if network.is_host():
		_show_status(tr("MP_HOSTING"), false)
	else:
		_show_status(tr("MP_CONNECTED"), false)
	refresh()


func _on_session_ended(reason: String) -> void:
	if _is_left(reason):
		_show_status(tr("MP_YOU_LEFT"), false)
	else:
		_show_status(tr("MP_SESSION_ENDED").format({"reason": reason}), true)
	_names.clear()
	refresh()


func _on_session_failed(reason: String) -> void:
	if _is_left(reason):
		_show_status(tr("MP_CANCELLED"), false)
	else:
		_show_status(tr("MP_COULD_NOT_CONNECT").format({"reason": reason}), true)
	refresh()


func _on_player_joined(peer_id: int, player_name: String) -> void:
	_names[peer_id] = player_name
	if peer_id != network.local_peer_id():
		_show_status(tr("MP_JOINED").format({"name": TesseraNameTags.display_name(network, peer_id)}), false)
	refresh()


func _on_player_left(peer_id: int) -> void:
	var n: String = _names.get(peer_id, tr("MP_A_PLAYER"))
	_names.erase(peer_id)
	_show_status(tr("MP_LEFT").format({"name": n}), false)
	refresh()


func _on_upnp_finished(mapped: bool, public_address: String, message: String) -> void:
	if mapped and not public_address.is_empty():
		_upnp_text = tr("MP_INTERNET_ADDRESS").format({"address": public_address, "port": network.port})
	else:
		_upnp_text = tr("MP_ROUTER").format({"message": _sentence(message)})
	refresh()


func _on_invite_code_ready(code: String) -> void:
	out_field.text = code
	if mode() == Mode.HOST_INVITE:
		_show_status(tr("MP_INVITE_READY"), false)
	else:
		_show_status(tr("MP_ANSWER_READY"), false)
	refresh()


func _lock_player() -> void:
	if network == null:
		return
	var p: TesseraPlayer = network.player
	if p == null and network.map != null:
		var list: Array[TesseraPlayer] = network.map.get_players()
		p = list[0] if not list.is_empty() else null
	if p == null or p.player_controller == null:
		return
	p.player_controller.lock(self)
	_locked_controller = p.player_controller


func _unlock_player() -> void:
	if _locked_controller != null:
		_locked_controller.unlock(self)
		_locked_controller = null


func _apply_metrics() -> void:
	if not is_inside_tree():
		return
	metrics = TRuntimeTheme.for_viewport(get_viewport(), min_font_size)
	root_control.theme = metrics.theme
	for c: Control in _sized:
		c.custom_minimum_size.y = metrics.touch
	_layout()


func _layout() -> void:
	if metrics == null:
		return
	var safe: Rect2 = metrics.safe_margins
	var w: float = root_control.size.x
	var g: int = metrics.gutter
	var side: float = maxf(0.0, (w - metrics.max_width) / 2.0)
	_margin.add_theme_constant_override(&"margin_left", int(maxf(g / 2.0 + safe.position.x, side)))
	_margin.add_theme_constant_override(&"margin_right", int(maxf(g / 2.0 + safe.size.x, side)))
	_margin.add_theme_constant_override(&"margin_top", int(g / 2.0 + safe.position.y))
	_margin.add_theme_constant_override(&"margin_bottom", int(g / 2.0 + safe.size.y))
	_content_margin.add_theme_constant_override(&"margin_right", metrics.spacing * 2)
	open_button.visible = show_open_button and not overlay.visible
	open_button.offset_right = -(g / 2.0 + safe.size.x)
	open_button.offset_top = g / 2.0 + safe.position.y
	open_button.offset_left = open_button.offset_right
	open_button.offset_bottom = open_button.offset_top


func _label(text: String, variation: StringName) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.theme_type_variation = variation
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 1
	return l


func _button(text: String, variation: StringName) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.theme_type_variation = variation
	b.custom_minimum_size.y = 48
	_sized.append(b)
	return b


func _keyed_button(key: String, variation: StringName) -> Button:
	var b: Button = _button(tr(key), variation)
	_keyed.append(b)
	_keys.append(key)
	return b


func _ellipsis(b: Button) -> void:
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _keyed_label(key: String, variation: StringName) -> Label:
	var l: Label = _label(tr(key), variation)
	_keyed.append(l)
	_keys.append(key)
	return l


func _keyed_field(key: String) -> LineEdit:
	var f: LineEdit = _field(tr(key))
	_keyed.append(f)
	_keys.append(key)
	return f


func _field(placeholder: String) -> LineEdit:
	var f: LineEdit = LineEdit.new()
	f.placeholder_text = placeholder
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.custom_minimum_size.y = 48
	_sized.append(f)
	return f
