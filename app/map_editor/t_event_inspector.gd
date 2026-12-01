class_name TEventInspector
extends PanelContainer
## The properties of the selected event, in the map editor's Events tab: its name, then for a
## character its sheet, facing, movement, whether it blocks, its script label, message, local id and
## hide flag; for a warp its kind, where it leads (map and warp there), its size and the facing on
## arrival. Each change is one undo step of the map (`TEditorMap.edit_events`).

signal changed
signal delete_requested

## Size of the sprite previews in the sprite picker.
const SPRITE_ICON: int = 32
const FACINGS: PackedStringArray = ["APP_EVENT_DOWN", "APP_EVENT_UP", "APP_EVENT_LEFT", "APP_EVENT_RIGHT"]
const MOVEMENTS: PackedStringArray = ["APP_EVENT_MOVE_FACE", "APP_EVENT_MOVE_LOOK", "APP_EVENT_MOVE_WANDER", "APP_EVENT_MOVE_BACK_FORTH",
	"APP_EVENT_MOVE_ROTATE", "APP_EVENT_MOVE_ROUTE", "APP_EVENT_MOVE_SWING", "APP_EVENT_MOVE_PATROL"]

var map: TEditorMap = null
var event: TMapEvent = null
var maps: PackedStringArray = PackedStringArray()
var sheets: PackedStringArray = PackedStringArray()
## Builds a module's fields for the event's component: func(map, event, edit: Callable) -> Control.
var component_panel: Callable = Callable()
var _rows: VBoxContainer = null


func _init() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rows = TUi.vbox(TTokens.SPACE_XS)
	add_child(_rows)
	visible = false


## Shows `value` of `p_map` (null hides the panel).
func show_event(p_map: TEditorMap, value: TMapEvent) -> void:
	map = p_map
	event = value
	visible = event != null
	for child: Node in _rows.get_children():
		child.queue_free()
	if event == null:
		return
	var top: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	var title: LineEdit = _line(event.name, func(text: String) -> void:
		var clean: String = text.strip_edges().validate_node_name()
		if clean.is_empty() or clean == event.name or map.event_named(clean) != null:
			return
		_edit(func() -> void: event.rename(clean)))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.editable = event.kind != TMapEvent.Kind.PLAYER
	top.add_child(title)
	if event.kind != TMapEvent.Kind.PLAYER:
		var remove: TIconButton = TIconButton.new()
		remove.icon_name = &"trash"
		remove.tooltip_text = "%s (%s)" % [tr("APP_EVENT_DELETE"), OS.get_keycode_string(KEY_DELETE)]
		remove.pressed.connect(func() -> void: delete_requested.emit())
		top.add_child(remove)
	_rows.add_child(top)
	var where: Label = TUi.label("%d, %d" % [event.cell.x, event.cell.y], TTokens.CAPTION)
	where.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_rows.add_child(where)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_S)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_XS)
	_rows.add_child(grid)
	if not event.component_name.is_empty() and component_panel.is_valid():
		var extra: Control = component_panel.call(map, event, _edit)
		if extra != null:
			_rows.add_child(extra)
			_rows.move_child(grid, _rows.get_child_count() - 1)
	if event.kind == TMapEvent.Kind.WARP:
		_warp_fields(grid)
	else:
		_character_fields(grid)


func _character_fields(grid: GridContainer) -> void:
	var sheet: OptionButton = _options(PackedStringArray(["—"]) + _file_names(sheets), sheets.find(event.sheet) + 1, func(i: int) -> void:
		_edit(func() -> void: event.sheet = sheets[i - 1] if i > 0 else ""))
	sheet.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sheet.add_theme_constant_override("icon_max_width", SPRITE_ICON)
	sheet.get_popup().add_theme_constant_override("icon_max_width", SPRITE_ICON)
	for i: int in sheets.size():
		sheet.set_item_icon(i + 1, TEditorScreen.sheet_frame(map.sheet_texture(sheets[i])))
	_field(grid, "APP_EVENT_SHEET", sheet)
	_field(grid, "APP_EVENT_FACING", _options(FACINGS, clampi(event.text("facing", "1").to_int(), 1, 4) - 1, func(i: int) -> void:
		_edit(func() -> void: event.set_raw("facing", str(i + 1) if i > 0 else ""))))
	if event.kind == TMapEvent.Kind.PLAYER:
		return
	_field(grid, "APP_EVENT_MOVEMENT", _options(MOVEMENTS, event.text("movement", "0").to_int(), func(i: int) -> void:
		_edit(func() -> void: event.set_raw("movement", str(i) if i > 0 else ""))))
	var solid: CheckBox = CheckBox.new()
	solid.button_pressed = event.text("solid", "true") != "false"
	solid.toggled.connect(func(on: bool) -> void: _edit(func() -> void: event.set_raw("solid", "" if on else "false")))
	_field(grid, "APP_EVENT_SOLID", solid)
	_field(grid, "APP_EVENT_SCRIPT", _line(event.event_text("script_label"), func(text: String) -> void:
		_edit(func() -> void: event.set_event_raw("script_label", TMapEvent.raw_string(text) if not text.is_empty() else ""))))
	_field(grid, "APP_EVENT_MESSAGE", _line(event.event_text("message"), func(text: String) -> void:
		_edit(func() -> void: event.set_event_raw("message", TMapEvent.raw_string(text) if not text.is_empty() else ""))))
	var local_id: SpinBox = SpinBox.new()
	local_id.max_value = 254
	local_id.value = event.event_text("local_id", "0").to_int()
	local_id.value_changed.connect(func(v: float) -> void:
		_edit(func() -> void: event.set_event_raw("local_id", str(int(v)) if v > 0 else "")))
	_field(grid, "APP_EVENT_LOCAL_ID", local_id)
	_field(grid, "APP_EVENT_FLAG", _line(event.event_text("event_flag"), func(text: String) -> void:
		_edit(func() -> void: event.set_event_raw("event_flag", TMapEvent.raw_string(text) if not text.is_empty() else ""))))


func _warp_fields(grid: GridContainer) -> void:
	_field(grid, "APP_EVENT_WARP_KIND", _options(PackedStringArray(["APP_EVENT_WARP_STEP", "APP_EVENT_WARP_DOOR"]), event.text("kind", "0").to_int(), func(i: int) -> void:
		_edit(func() -> void: event.set_raw("kind", str(i) if i > 0 else ""))))
	var target: String = event.text("target_map")
	_field(grid, "APP_EVENT_TARGET_MAP", _options(PackedStringArray(["—"]) + _map_names(maps), maps.find(target) + 1, func(i: int) -> void:
		_edit(func() -> void: event.set_raw("target_map", TMapEvent.raw_string(maps[i - 1]) if i > 0 else ""))))
	var warps: PackedStringArray = TEditorMap.warp_names(map.project_dir, target) if not target.is_empty() else PackedStringArray()
	var current: String = event.text("target_warp")
	if not current.is_empty() and not warps.has(current):
		warps.append(current)
	_field(grid, "APP_EVENT_TARGET_WARP", _options(PackedStringArray(["—"]) + warps, warps.find(current) + 1, func(i: int) -> void:
		_edit(func() -> void: event.set_raw("target_warp", TMapEvent.raw_string(warps[i - 1], true) if i > 0 else ""))))
	var size_row: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	var cells: Vector2i = event.size()
	var w: SpinBox = _small_spin(cells.x)
	var h: SpinBox = _small_spin(cells.y)
	var apply_size: Callable = func(_v: float) -> void:
		var value: Vector2i = Vector2i(int(w.value), int(h.value))
		_edit(func() -> void: event.set_raw("size", "Vector2i(%d, %d)" % [value.x, value.y] if value != Vector2i.ONE else ""))
	w.value_changed.connect(apply_size)
	h.value_changed.connect(apply_size)
	size_row.add_child(w)
	size_row.add_child(h)
	_field(grid, "APP_EVENT_SIZE", size_row)
	var facings: PackedStringArray = PackedStringArray(["APP_EVENT_NONE"]) + FACINGS
	_field(grid, "APP_EVENT_ARRIVAL", _options(facings, event.text("arrival_facing", "0").to_int(), func(i: int) -> void:
		_edit(func() -> void: event.set_raw("arrival_facing", str(i) if i > 0 else ""))))


## Applies a change to the event as one undo step.
func _edit(change: Callable) -> void:
	map.edit_events(change, tr("APP_HISTORY_EDIT").format({"name": event.name}))
	changed.emit()


func _field(grid: GridContainer, key: String, control: Control) -> void:
	var label: Label = TUi.label(key, TTokens.SECONDARY_TEXT)
	grid.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(control)


func _options(items: PackedStringArray, selected: int, on_select: Callable) -> OptionButton:
	var options: OptionButton = OptionButton.new()
	options.clip_text = true
	options.fit_to_longest_item = false
	options.custom_minimum_size = Vector2(120, 0)
	for item: String in items:
		options.add_item(item)
	options.select(maxi(0, selected))
	options.item_selected.connect(on_select)
	return options


func _line(value: String, on_set: Callable) -> LineEdit:
	var line: LineEdit = LineEdit.new()
	line.text = value
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.custom_minimum_size = Vector2(120, 0)
	var commit: Callable = func() -> void:
		if line.text != value:
			on_set.call(line.text)
	line.text_submitted.connect(func(_text: String) -> void: commit.call())
	line.focus_exited.connect(commit)
	return line


func _small_spin(value: int) -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.min_value = 1
	spin.max_value = 32
	spin.value = value
	spin.get_line_edit().add_theme_constant_override("minimum_character_width", 1)
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return spin


static func _file_names(paths: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for path: String in paths:
		out.append(path.get_file().get_basename())
	return out


static func _map_names(paths: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for path: String in paths:
		out.append(path.trim_prefix("res://").trim_prefix("maps/").get_basename())
	return out
