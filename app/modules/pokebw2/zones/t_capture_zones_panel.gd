class_name TCaptureZonesPanel
extends VBoxContainer
## The Capture zones tab of the map editor (the Pokémon module): the open map's capture zones for the
## challenge rules (`TBw2CaptureZones`). The map's zone (`capture_zone`; none: its place name), the
## parts of the map that are zones of their own (`capture_zone_areas`), drawn as rectangles over the
## map (`TMapView.set_areas`: a drag over the map adds one of the zone chosen in "New areas", a click
## selects one), and the project's zones with their shown names (`data/capture_zones.json`). Every
## change is written at once (`TMapPropertiesText`, the map file; the zones file).

const FILE: String = "data/capture_zones.json"
const PROPERTY_ZONE: String = "capture_zone"
const PROPERTY_AREAS: String = "capture_zone_areas"
## How much an area's colour turns per zone (golden angle), so neighbours differ.
const HUE_STEP: float = 0.381966

var project_path: String = ""
var map: TEditorMap = null
var text: TMapPropertiesText = null
var view: TMapView = null
## The project's zones: `{"id", "name"}`.
var zones: Array[Dictionary] = []
## The map's areas: `{"zone": String, "cells": Rect2i}`.
var areas: Array[Dictionary] = []
var selected: int = -1
var new_zone: String = ""

var map_zone_picker: OptionButton = null
var new_zone_picker: OptionButton = null
var area_rows: VBoxContainer = null
var zone_rows: VBoxContainer = null
var new_id: LineEdit = null


func _init(p_project_path: String = "", p_map: TEditorMap = null) -> void:
	project_path = p_project_path
	map = p_map
	text = TMapPropertiesText.new(map)
	add_theme_constant_override("separation", TTokens.SPACE_S)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(TUi.wrapped_label("APP_ZONES_INFO", TTokens.CAPTION))
	add_child(TUi.label("APP_ZONES_MAP_ZONE", TTokens.FIELD_LABEL))
	map_zone_picker = _picker()
	map_zone_picker.item_selected.connect(_on_map_zone_picked)
	add_child(map_zone_picker)
	add_child(TUi.label("APP_ZONES_NEW_AREAS", TTokens.FIELD_LABEL))
	new_zone_picker = _picker()
	new_zone_picker.item_selected.connect(_on_new_zone_picked)
	add_child(new_zone_picker)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(TUi.label("APP_ZONES_AREAS", TTokens.CARD_TITLE))
	area_rows = TUi.vbox(TTokens.SPACE_XS)
	body.add_child(area_rows)
	body.add_child(TUi.label("APP_ZONES_PROJECT", TTokens.CARD_TITLE))
	zone_rows = TUi.vbox(TTokens.SPACE_XS)
	body.add_child(zone_rows)
	var adding: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	new_id = LineEdit.new()
	new_id.placeholder_text = "APP_ZONES_NEW_ID"
	new_id.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_id.text_submitted.connect(func(_submitted: String) -> void: add_zone())
	adding.add_child(new_id)
	var add: Button = TUi.button("APP_ZONES_ADD", TTokens.SECONDARY_BUTTON, &"plus")
	add.pressed.connect(add_zone)
	adding.add_child(add)
	body.add_child(adding)
	scroll.add_child(body)
	add_child(scroll)
	load_zones()
	load_areas()
	refresh()


## Called by the editor with its map view: the areas show over the map and a drag adds one.
func attach_map_view(p_view: TMapView) -> void:
	view = p_view
	if view == null:
		return
	view.area_drawn.connect(add_area)
	view.area_clicked.connect(select_area)
	_show_on_map()


func zones_path() -> String:
	return project_path.path_join(FILE)


func load_zones() -> void:
	zones.clear()
	if FileAccess.file_exists(zones_path()):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(zones_path()))
		var list: Variant = (parsed as Dictionary).get("zones") if parsed is Dictionary else null
		if list is Array:
			for entry: Variant in list as Array:
				if entry is Dictionary and not str((entry as Dictionary).get("id", "")).is_empty():
					zones.append({"id": str((entry as Dictionary)["id"]), "name": str((entry as Dictionary).get("name", ""))})
	if new_zone.is_empty() and not zones.is_empty():
		new_zone = str(zones[0]["id"])


func save_zones() -> Error:
	DirAccess.make_dir_recursive_absolute(zones_path().get_base_dir())
	var file: FileAccess = FileAccess.open(zones_path(), FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"zones": zones}, "\t", false) + "\n")
	return OK


func zone_ids() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for entry: Dictionary in zones:
		out.append(str(entry["id"]))
	return out


## Adds a zone with the id written (capitals, as the place keys) to the project's zones.
func add_zone() -> void:
	var id: String = new_id.text.strip_edges().to_upper().replace(" ", "_")
	if id.is_empty() or zone_ids().has(id):
		return
	zones.append({"id": id, "name": id})
	new_id.text = ""
	new_zone = id
	save_zones()
	refresh()


func load_areas() -> void:
	areas.clear()
	var raw: String = text.raw(PROPERTY_AREAS) if map != null else ""
	if raw.is_empty():
		return
	var parsed: Variant = str_to_var(raw)
	if not parsed is Array:
		return
	for entry: Variant in parsed as Array:
		if entry is Dictionary and (entry as Dictionary).get("cells") is Rect2i:
			areas.append({"zone": str((entry as Dictionary).get("zone", "")), "cells": (entry as Dictionary)["cells"]})


## The areas as the map file writes them (one line).
static func areas_raw(list: Array[Dictionary]) -> String:
	if list.is_empty():
		return ""
	var parts: PackedStringArray = PackedStringArray()
	for entry: Dictionary in list:
		var cells: Rect2i = entry["cells"] as Rect2i
		parts.append("{\"cells\": Rect2i(%d, %d, %d, %d), \"zone\": &\"%s\"}" % [cells.position.x, cells.position.y, cells.size.x, cells.size.y, str(entry["zone"]).c_escape()])
	return "Array[Dictionary]([%s])" % ", ".join(parts)


func save_areas() -> Error:
	if map == null:
		return ERR_UNCONFIGURED
	return text.set_raw(PROPERTY_AREAS, areas_raw(areas), TMapEncounters.BW2_PROPERTIES)


## A new area of the zone chosen in "New areas" (a drag over the map).
func add_area(cells: Rect2i) -> void:
	if new_zone.is_empty() or not cells.has_area():
		return
	areas.append({"zone": new_zone, "cells": cells})
	selected = areas.size() - 1
	save_areas()
	refresh()


func select_area(index: int) -> void:
	selected = index if index >= 0 and index < areas.size() else -1
	refresh()


func remove_area(index: int) -> void:
	if index < 0 or index >= areas.size():
		return
	areas.remove_at(index)
	selected = -1
	save_areas()
	refresh()


func set_area_zone(picked: int, index: int, picker: OptionButton) -> void:
	if index < 0 or index >= areas.size():
		return
	areas[index]["zone"] = picker.get_item_text(picked)
	save_areas()
	refresh()


## The map's whole zone ("" for its place name).
func map_zone() -> String:
	return str(str_to_var(text.raw(PROPERTY_ZONE))) if map != null and not text.raw(PROPERTY_ZONE).is_empty() else ""


func set_map_zone(zone: String) -> void:
	if map == null:
		return
	text.set_raw(PROPERTY_ZONE, "" if zone.is_empty() else "&\"%s\"" % zone.c_escape(), TMapEncounters.BW2_PROPERTIES)
	refresh()


## The colour of `zone`'s areas.
func zone_color(zone: String) -> Color:
	var at: int = zone_ids().find(zone)
	var hue: float = fposmod((at if at >= 0 else zone.hash() % 97) * HUE_STEP, 1.0)
	return Color.from_hsv(hue, 0.7, 1.0)


func refresh() -> void:
	_fill_pickers()
	_fill_areas()
	_fill_zones()
	_show_on_map()


func _fill_pickers() -> void:
	map_zone_picker.clear()
	map_zone_picker.add_item(tr("APP_ZONES_PLACE_NAME"))
	var current: String = map_zone()
	for id: String in zone_ids():
		map_zone_picker.add_item(id)
		if id == current:
			map_zone_picker.select(map_zone_picker.item_count - 1)
	if not current.is_empty() and not zone_ids().has(current):
		map_zone_picker.add_item(current)
		map_zone_picker.select(map_zone_picker.item_count - 1)
	new_zone_picker.clear()
	for id: String in zone_ids():
		new_zone_picker.add_item(id)
		if id == new_zone:
			new_zone_picker.select(new_zone_picker.item_count - 1)
	new_zone_picker.disabled = zones.is_empty()


func _fill_areas() -> void:
	for child: Node in area_rows.get_children():
		area_rows.remove_child(child)
		child.queue_free()
	if areas.is_empty():
		area_rows.add_child(TUi.wrapped_label("APP_ZONES_NO_AREAS", TTokens.SECONDARY_TEXT))
		return
	for index: int in areas.size():
		var entry: Dictionary = areas[index]
		var row: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
		var swatch: ColorRect = ColorRect.new()
		swatch.custom_minimum_size = Vector2(6, 0)
		swatch.color = zone_color(str(entry["zone"]))
		row.add_child(swatch)
		var pick: Button = TUi.button(_cells_text(entry["cells"] as Rect2i), TTokens.FLAT_BUTTON if index != selected else TTokens.SECONDARY_BUTTON)
		pick.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		pick.pressed.connect(select_area.bind(index))
		row.add_child(pick)
		var picker: OptionButton = _picker()
		for id: String in zone_ids():
			picker.add_item(id)
			if id == str(entry["zone"]):
				picker.select(picker.item_count - 1)
		if not zone_ids().has(str(entry["zone"])):
			picker.add_item(str(entry["zone"]))
			picker.select(picker.item_count - 1)
		picker.item_selected.connect(set_area_zone.bind(index, picker))
		row.add_child(picker)
		var remove: TIconButton = TIconButton.new(&"trash", "APP_ZONES_REMOVE_AREA")
		remove.pressed.connect(remove_area.bind(index))
		row.add_child(remove)
		area_rows.add_child(row)


## A zone picker: zone ids as they are (not translated), as wide as the panel lets it be.
static func _picker() -> OptionButton:
	var picker: OptionButton = OptionButton.new()
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	picker.fit_to_longest_item = false
	picker.clip_text = true
	picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return picker


static func _cells_text(cells: Rect2i) -> String:
	return "%d, %d · %d × %d" % [cells.position.x, cells.position.y, cells.size.x, cells.size.y]


func _fill_zones() -> void:
	for child: Node in zone_rows.get_children():
		zone_rows.remove_child(child)
		child.queue_free()
	if zones.is_empty():
		zone_rows.add_child(TUi.wrapped_label("APP_ZONES_NONE", TTokens.SECONDARY_TEXT))
	for index: int in zones.size():
		var entry: Dictionary = zones[index]
		var row: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
		var swatch: ColorRect = ColorRect.new()
		swatch.custom_minimum_size = Vector2(6, 0)
		swatch.color = zone_color(str(entry["id"]))
		row.add_child(swatch)
		var id_label: Label = TUi.label(str(entry["id"]), TTokens.BODY_STRONG)
		id_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		id_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		id_label.size_flags_stretch_ratio = 0.8
		id_label.clip_text = true
		row.add_child(id_label)
		var name_field: LineEdit = LineEdit.new()
		name_field.custom_minimum_size = Vector2(60, 0)
		name_field.text = str(entry["name"])
		name_field.placeholder_text = "APP_ZONES_NAME"
		name_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_field.text_changed.connect(_set_zone_name.bind(index))
		row.add_child(name_field)
		var remove: TIconButton = TIconButton.new(&"trash", "APP_ZONES_REMOVE_ZONE")
		remove.pressed.connect(_remove_zone.bind(index))
		row.add_child(remove)
		zone_rows.add_child(row)


func _set_zone_name(value: String, index: int) -> void:
	zones[index]["name"] = value.strip_edges()
	save_zones()


func _remove_zone(index: int) -> void:
	var id: String = str(zones[index]["id"])
	zones.remove_at(index)
	if new_zone == id:
		new_zone = str(zones[0]["id"]) if not zones.is_empty() else ""
	save_zones()
	refresh()


func _on_map_zone_picked(index: int) -> void:
	set_map_zone("" if index == 0 else map_zone_picker.get_item_text(index))


func _on_new_zone_picked(index: int) -> void:
	new_zone = new_zone_picker.get_item_text(index)


func _show_on_map() -> void:
	if view == null:
		return
	var list: Array[Dictionary] = []
	for entry: Dictionary in areas:
		list.append({"rect": entry["cells"], "color": zone_color(str(entry["zone"])), "label": str(entry["zone"])})
	view.set_areas(list, selected, not zones.is_empty())
