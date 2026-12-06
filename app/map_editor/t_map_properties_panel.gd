class_name TMapPropertiesPanel
extends VBoxContainer
## The open map's properties: with `ALL_GROUPS` every group as a section that folds (the map
## editor's Properties tab: place, music and weather, rules, the groups modules add; the
## connections have a tab of their own, `CONNECTIONS_GROUP`),
## or the fields of one group, or the map's connections; written to the map file as they change
## (`TMapPropertiesText`). A field is a Dictionary: `key` (the property), `label`, `type` (bool,
## enum, int, name, text, map, audio), `default` (its raw value when unset), `group`, `options` (for
## enum; `offset` is the value of the first option, -1 for "the game's setting"), `min` and `max` (for int) and `script` (the module's properties class, "" for the rpg one).
## A `region` field is the region the map is in, kept in the project's `data/regions.json`
## (`TRegions`), not in the map file; a map in a region is offered only that region and none (taken
## out first, it can go to another).
## The connections page has a row per neighbour (side, map, offset), mirrored on the neighbour.

## The connections were changed (the view shows the neighbours again).
signal connections_changed

const RPG_FIELDS: Array[Dictionary] = [
	{"key": "place_name_key", "label": "APP_MAP_PLACE_KEY", "type": &"name", "default": "", "group": "APP_MAP_GROUP_PLACE"},
	{"key": "kind", "label": "APP_MAP_KIND", "type": &"enum", "default": "0", "group": "APP_MAP_GROUP_PLACE",
		"options": ["APP_MAP_KIND_NONE", "APP_MAP_KIND_TOWN", "APP_MAP_KIND_CITY", "APP_MAP_KIND_ROUTE", "APP_MAP_KIND_UNDERGROUND",
			"APP_MAP_KIND_UNDERWATER", "APP_MAP_KIND_OCEAN_ROUTE", "APP_MAP_KIND_INDOOR"]},
	{"key": "region", "label": "APP_MAP_REGION", "type": &"region", "default": "", "group": "APP_MAP_GROUP_PLACE"},
	{"key": "floor_number", "label": "APP_MAP_FLOOR", "type": &"int", "default": "0", "min": -128, "max": 127, "group": "APP_MAP_GROUP_PLACE"},
	{"key": "place_display", "label": "APP_MAP_PLACE_DISPLAY", "type": &"enum", "default": "1", "group": "APP_MAP_GROUP_PLACE",
		"options": ["APP_MAP_DISPLAY_NEVER", "APP_MAP_DISPLAY_ALWAYS", "APP_MAP_DISPLAY_CONTINUE", "APP_MAP_DISPLAY_NOT_CONTINUE"]},
	{"key": "music", "label": "APP_MAP_MUSIC", "type": &"audio", "default": "", "group": "APP_MAP_GROUP_AMBIENCE"},
	{"key": "weather", "label": "APP_MAP_WEATHER", "type": &"enum", "default": "0", "group": "APP_MAP_GROUP_AMBIENCE",
		"options": ["APP_MAP_WEATHER_NONE", "APP_MAP_WEATHER_CLEAR", "APP_MAP_WEATHER_CLOUDY", "APP_MAP_WEATHER_OVERCAST", "APP_MAP_WEATHER_RAIN",
			"APP_MAP_WEATHER_DOWNPOUR", "APP_MAP_WEATHER_THUNDER", "APP_MAP_WEATHER_SNOW", "APP_MAP_WEATHER_BLIZZARD", "APP_MAP_WEATHER_FOG",
			"APP_MAP_WEATHER_SAND", "APP_MAP_WEATHER_ASH", "APP_MAP_WEATHER_SUN", "APP_MAP_WEATHER_BUBBLES"]},
	{"key": "dark", "label": "APP_MAP_DARK", "type": &"bool", "default": "false", "group": "APP_MAP_GROUP_AMBIENCE"},
	{"key": "screen_effects", "label": "APP_MAP_SCREEN_EFFECTS", "type": &"bool", "default": "true", "group": "APP_MAP_GROUP_AMBIENCE"},
	{"key": "light", "label": "APP_MAP_LIGHT", "type": &"enum", "default": "0", "group": "APP_MAP_GROUP_AMBIENCE",
		"options": ["APP_MAP_LIGHT_AUTO", "APP_MAP_LIGHT_OUTDOORS", "APP_MAP_LIGHT_INDOORS", "APP_MAP_LIGHT_CAVE"]},
	{"key": "tone", "label": "APP_MAP_TONE", "type": &"enum", "default": "0", "group": "APP_MAP_GROUP_AMBIENCE",
		"options": ["APP_MAP_TONE_NONE", "APP_MAP_TONE_SNOW"]},
	{"key": "allow_running", "label": "APP_MAP_RUNNING", "type": &"bool", "default": "true", "group": "APP_MAP_GROUP_RULES"},
	{"key": "allow_followers", "label": "APP_MAP_FOLLOWERS", "type": &"bool", "default": "true", "group": "APP_MAP_GROUP_RULES"},
]
const CONNECTIONS_GROUP: String = "APP_MAP_GROUP_CONNECTIONS"
## The group that shows every group, each in a section.
const ALL_GROUPS: String = ""
## Which sections are folded, kept while the app runs.
static var folded: Dictionary[String, bool] = {}
const SIDES: PackedStringArray = ["APP_EVENT_DOWN", "APP_EVENT_UP", "APP_EVENT_LEFT", "APP_EVENT_RIGHT"]
const AUDIO_EXTENSIONS: PackedStringArray = ["ogg", "mp3", "wav"]
const MUSIC_DIRS: PackedStringArray = ["music", "bgm", "songs"]

var map: TEditorMap = null
var fields: Array[Dictionary] = []
var maps: PackedStringArray = PackedStringArray()
var music: PackedStringArray = PackedStringArray()
var text: TMapPropertiesText = null
var _connections_box: VBoxContainer = null
## The group shown (`CONNECTIONS_GROUP` for the connections).
var group: String = ""
## The sections of `ALL_GROUPS`, by group.
var sections: Dictionary[String, FoldableContainer] = {}


func _init(p_map: TEditorMap = null, extra_fields: Array[Dictionary] = [], p_maps: PackedStringArray = PackedStringArray(), p_group: String = "APP_MAP_GROUP_PLACE") -> void:
	map = p_map
	maps = p_maps
	group = p_group
	fields.assign(RPG_FIELDS)
	fields.append_array(extra_fields)
	add_theme_constant_override("separation", TTokens.SPACE_S)
	if map == null:
		return
	text = TMapPropertiesText.new(map)
	music = music_files(map.project_dir)
	if group == ALL_GROUPS:
		for shown: String in groups_of(fields):
			if shown == CONNECTIONS_GROUP:
				continue
			var section: FoldableContainer = FoldableContainer.new()
			section.title = shown
			section.folded = folded.get(shown, false)
			section.tree_exiting.connect(func() -> void: folded[shown] = section.folded)
			add_child(section)
			sections[shown] = section
			var body: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
			section.add_child(body)
			_fill_group(shown, body)
	else:
		_fill_group(group, self)
	_no_wide_pickers(self)


## Pickers as narrow as their column, not as wide as their longest choice (the maps, the battle
## backgrounds), so the panel keeps the side panel's width.
static func _no_wide_pickers(under: Node) -> void:
	for found: Node in under.find_children("*", "OptionButton", true, false):
		(found as OptionButton).fit_to_longest_item = false


func _fill_group(shown: String, into: Control) -> void:
	if shown == CONNECTIONS_GROUP:
		_connections_box = TUi.vbox(TTokens.SPACE_S)
		into.add_child(_connections_box)
		_rebuild_connections()
	else:
		_add_group(shown, into)


## Unfolds the section of `shown` (with `ALL_GROUPS`) and gives it back, null when there is none.
func open_section(shown: String) -> FoldableContainer:
	var section: FoldableContainer = sections.get(shown)
	if section != null:
		section.folded = false
	return section


## The property groups of `fields` in order (each a tab of the editor), connections last.
static func groups_of(all_fields: Array[Dictionary]) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for field: Dictionary in all_fields:
		if not out.has(field["group"]):
			out.append(field["group"])
	out.append(CONNECTIONS_GROUP)
	return out


## The value shown for a field: its raw value, or its default.
func value(field: Dictionary) -> String:
	if field["type"] == &"region":
		return str(TRegions.of_map(map.res_path, TRegions.read(map.project_dir)).get("id", ""))
	var raw: String = text.raw(field["key"])
	if raw.is_empty():
		return str(field.get("default", ""))
	match field["type"]:
		&"name", &"text", &"map":
			return TMapEvent.value_text(raw)
		&"audio":
			var ext: TGodotText.Section = map.text.ext_resource(TGodotText.reference_id(raw))
			return ext.attribute("path") if ext != null else ""
	return raw


## Sets a field from what its control shows and writes the map file. Returns an error.
func set_value(field: Dictionary, shown: String) -> Error:
	if field["type"] == &"region":
		return TRegions.assign(map.project_dir, map.res_path, shown)
	var raw: String = shown
	match field["type"]:
		&"name":
			raw = TMapEvent.raw_string(shown, true) if not shown.is_empty() else ""
		&"text", &"map":
			raw = TMapEvent.raw_string(shown) if not shown.is_empty() else ""
		&"audio":
			raw = "ExtResource(\"%s\")" % map.ext_id("AudioStream", shown) if not shown.is_empty() else ""
	if raw == str(field.get("default", "")):
		raw = ""
	return text.set_raw(field["key"], raw, str(field.get("script", "")))


## Adds a connection to the first side with none, to the first other map, and writes both maps.
func add_connection() -> TMapConnections.Link:
	var links: Array[TMapConnections.Link] = TMapConnections.read(map)
	var used: Array[int] = []
	for link: TMapConnections.Link in links:
		used.append(link.side)
	var side: int = TDir.DOWN
	for candidate: int in [TDir.DOWN, TDir.UP, TDir.LEFT, TDir.RIGHT]:
		if not used.has(candidate):
			side = candidate
			break
	var other: String = ""
	for path: String in maps:
		if path != map.res_path:
			other = path
			break
	if other.is_empty():
		return null
	var added: TMapConnections.Link = TMapConnections.Link.make(side, 0, other)
	links.append(added)
	set_connections(links)
	return added


## Writes the connections (mirrored on the neighbours) and shows them again.
func set_connections(links: Array[TMapConnections.Link]) -> void:
	TMapConnections.set_mirrored(map, links)
	connections_changed.emit()
	_rebuild_connections.call_deferred()


func _rebuild_connections() -> void:
	if _connections_box == null:
		return
	for child: Node in _connections_box.get_children():
		child.queue_free()
	var links: Array[TMapConnections.Link] = TMapConnections.read(map)
	for i: int in links.size():
		_connections_box.add_child(_connection_row(links, i))
	var add: Button = TUi.button("APP_MAP_CONNECTION_ADD", TTokens.SECONDARY_BUTTON, &"plus")
	add.pressed.connect(func() -> void: add_connection())
	_connections_box.add_child(add)
	_no_wide_pickers(_connections_box)


func _connection_row(links: Array[TMapConnections.Link], index: int) -> Control:
	var link: TMapConnections.Link = links[index]
	var card: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	var lower: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	card.add_child(row)
	card.add_child(lower)
	var side: OptionButton = OptionButton.new()
	for key: String in SIDES:
		side.add_item(key)
	side.select(clampi(link.side - 1, 0, 3))
	side.custom_minimum_size = Vector2(64, 0)
	side.clip_text = true
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.item_selected.connect(func(i: int) -> void:
		link.side = i + 1
		set_connections(links))
	lower.add_child(side)
	var target: OptionButton = OptionButton.new()
	target.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	target.clip_text = true
	target.custom_minimum_size = Vector2(48, 0)
	target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var choices: PackedStringArray = PackedStringArray()
	for path: String in maps:
		if path != map.res_path:
			choices.append(path)
			target.add_item(path.get_file().get_basename())
	target.select(maxi(0, choices.find(link.map)))
	target.item_selected.connect(func(i: int) -> void:
		link.map = choices[i]
		set_connections(links))
	row.add_child(target)
	var offset: SpinBox = SpinBox.new()
	offset.min_value = -999
	offset.max_value = 999
	offset.value = link.offset
	offset.tooltip_text = "APP_MAP_CONNECTION_OFFSET"
	offset.custom_minimum_size = Vector2(96, 0)
	offset.get_line_edit().expand_to_text_length = false
	offset.get_line_edit().add_theme_constant_override("minimum_character_width", 1)
	offset.value_changed.connect(func(v: float) -> void:
		link.offset = int(v)
		set_connections(links))
	lower.add_child(offset)
	var remove: TIconButton = TIconButton.new()
	remove.icon_name = &"trash"
	remove.tooltip_text = "APP_MAP_CONNECTION_REMOVE"
	remove.pressed.connect(func() -> void:
		links.remove_at(index)
		set_connections(links))
	row.add_child(remove)
	return card


func _add_group(shown: String, into: Control) -> void:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_S)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	into.add_child(grid)
	for field: Dictionary in fields:
		if field["group"] == shown:
			var label: Label = TUi.label(field["label"], TTokens.SECONDARY_TEXT)
			grid.add_child(label)
			var control: Control = _control(field)
			control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(control)


func _control(field: Dictionary) -> Control:
	var current: String = value(field)
	match field["type"]:
		&"bool":
			var check: CheckBox = CheckBox.new()
			check.button_pressed = current == "true"
			check.toggled.connect(func(on: bool) -> void: set_value(field, "true" if on else "false"))
			return check
		&"enum":
			var options: OptionButton = OptionButton.new()
			options.clip_text = true
			options.custom_minimum_size = Vector2(100, 0)
			for item: Variant in field.get("options", []):
				options.add_item(str(item))
			var offset: int = int(field.get("offset", 0))
			options.select(clampi(current.to_int() - offset, 0, options.item_count - 1))
			options.item_selected.connect(func(i: int) -> void: set_value(field, str(i + offset)))
			return options
		&"int":
			var spin: SpinBox = SpinBox.new()
			spin.min_value = int(field.get("min", 0))
			spin.max_value = int(field.get("max", 100))
			spin.value = current.to_int()
			spin.get_line_edit().add_theme_constant_override("minimum_character_width", 2)
			spin.value_changed.connect(func(v: float) -> void: set_value(field, str(int(v))))
			return spin
		&"region":
			var ids: PackedStringArray = PackedStringArray([""])
			var pick_region: OptionButton = OptionButton.new()
			pick_region.clip_text = true
			pick_region.custom_minimum_size = Vector2(100, 0)
			pick_region.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			pick_region.add_item("—")
			for region: Dictionary in TRegions.regions(TRegions.read(map.project_dir)):
				if not current.is_empty() and str(region.get("id", "")) != current:
					continue
				pick_region.add_item(str(region.get("name", "")))
				ids.append(str(region.get("id", "")))
			pick_region.select(maxi(ids.find(current), 0))
			pick_region.item_selected.connect(func(i: int) -> void: set_value(field, ids[i]))
			return pick_region
		&"map", &"audio":
			var choices: PackedStringArray = maps if field["type"] == &"map" else music
			var pick: OptionButton = OptionButton.new()
			pick.clip_text = true
			pick.custom_minimum_size = Vector2(100, 0)
			pick.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			pick.add_item("—")
			for path: String in choices:
				pick.add_item(path.get_file().get_basename())
				pick.set_item_tooltip(pick.item_count - 1, path)
			pick.select(choices.find(current) + 1)
			pick.item_selected.connect(func(i: int) -> void: set_value(field, choices[i - 1] if i > 0 else ""))
			return pick
	var line: LineEdit = LineEdit.new()
	line.text = current
	line.custom_minimum_size = Vector2(100, 0)
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var commit: Callable = func() -> void:
		if line.text != value(field):
			set_value(field, line.text.strip_edges())
	line.text_submitted.connect(func(_t: String) -> void: commit.call())
	line.focus_exited.connect(commit)
	return line


## The project's music: audio files in folders named like `MUSIC_DIRS` (cries and sounds stay out).
static func music_files(project_dir: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	_collect_music(project_dir, "assets", false, out)
	out.sort()
	return out


static func _collect_music(project_dir: String, relative: String, inside: bool, out: PackedStringArray) -> void:
	var here: bool = inside or MUSIC_DIRS.has(relative.get_file().to_lower())
	var dir: String = project_dir.path_join(relative)
	if here:
		for file: String in DirAccess.get_files_at(dir):
			if AUDIO_EXTENSIONS.has(file.get_extension().to_lower()):
				out.append("res://" + relative.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			_collect_music(project_dir, relative.path_join(sub), here, out)
