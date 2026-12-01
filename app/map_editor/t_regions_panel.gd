class_name TRegionsPanel
extends HBoxContainer
## The editor's Regions module: the project's regions (`TRegions`, `data/regions.json`) on the left
## (New region), the chosen one's name and the fields modules add (`TAppModule.region_fields`), and
## its maps: every map of the project with a check, a search, Check shown / Uncheck shown for what the
## search keeps, and Add group to put a whole map group (`data/map_groups.json`) in it at once. A map
## is in one region: checking it here takes it out of the other, whose name it shows. Every change
## is written at once.

## A region's data changed (written).
signal changed

const LIST_WIDTH: int = 260
const GROUPS_FILE: String = "data/map_groups.json"

var project_dir: String = ""
var fields: Array[Dictionary] = []
var data: Dictionary = {}
## The id of the region shown ("" when there is none).
var current: String = ""
var maps: PackedStringArray = PackedStringArray()
var list: ItemList = null
var search: LineEdit = null
var name_field: LineEdit = null
var _ids: PackedStringArray = PackedStringArray()
var _sheet: VBoxContainer = null
var _map_box: VBoxContainer = null
## The check of each map shown, by its path.
var checks: Dictionary[String, CheckBox] = {}


func _init(p_project_dir: String = "", p_fields: Array[Dictionary] = []) -> void:
	project_dir = p_project_dir
	fields = p_fields
	add_theme_constant_override("separation", TTokens.SPACE_M)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	data = TRegions.read(project_dir)
	maps = TEditorMap.list(project_dir)
	add_child(_list_card())
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	_sheet = TUi.vbox(TTokens.SPACE_M)
	_sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_sheet)
	var all: Array[Dictionary] = TRegions.regions(data)
	show_region(str(all[0].get("id", "")) if not all.is_empty() else "")


## Makes a region named `region_name` and shows it; returns its id.
func new_region(region_name: String = "") -> String:
	var shown_name: String = region_name if not region_name.is_empty() else tr("APP_REGIONS_NEW_NAME").format({"n": TRegions.regions(data).size() + 1})
	var id: String = TRegions.add(data, shown_name)
	_write()
	show_region(id)
	return id


## Shows the region `id` ("" for none).
func show_region(id: String) -> void:
	current = id
	_refresh_list()
	_build_sheet()


## Renames the region shown.
func set_region_name(region_name: String) -> void:
	var region: Dictionary = TRegions.region(current, data)
	if region.is_empty() or region_name.strip_edges().is_empty():
		return
	region["name"] = region_name.strip_edges()
	_write()
	_refresh_list()


## Sets a module's field on the region shown ("" removes it).
func set_region_field(key: String, value: String) -> void:
	var region: Dictionary = TRegions.region(current, data)
	if region.is_empty():
		return
	if value.is_empty():
		region.erase(key)
	else:
		region[key] = value
	_write()


## Puts `paths` in the region shown (`on`) or takes them out of it.
func set_maps(paths: PackedStringArray, on: bool) -> void:
	if current.is_empty():
		return
	for res_path: String in paths:
		var in_it: bool = (TRegions.region(current, data).get("maps", []) as Array).has(res_path)
		if on and not in_it:
			TRegions.set_map(data, res_path, current)
		elif not on and in_it:
			TRegions.set_map(data, res_path, "")
	_write()
	_refresh_list()
	_fill_maps()


## Puts every map of the map group `group_name` in the region shown.
func add_group(group_name: String) -> void:
	for group: Dictionary in map_groups():
		if str(group.get("name", "")) == group_name:
			set_maps(PackedStringArray(group.get("maps", []) as Array), true)


## The project's map groups (the map list's Groups view).
func map_groups() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var path: String = project_dir.path_join(GROUPS_FILE)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if parsed is Dictionary:
		for group: Variant in (parsed as Dictionary).get("groups", []):
			if group is Dictionary:
				out.append(group as Dictionary)
	return out


## The maps the search keeps (name or path holding its text).
func shown_maps() -> PackedStringArray:
	var needle: String = search.text.strip_edges().to_lower() if search != null else ""
	var out: PackedStringArray = PackedStringArray()
	for res_path: String in maps:
		if needle.is_empty() or res_path.to_lower().contains(needle):
			out.append(res_path)
	return out


## Deletes the region shown (its maps are left in none).
func delete_region() -> void:
	var all: Array = data.get("regions", []) as Array
	for i: int in all.size():
		if all[i] is Dictionary and str((all[i] as Dictionary).get("id", "")) == current:
			all.remove_at(i)
			break
	_write()
	var rest: Array[Dictionary] = TRegions.regions(data)
	show_region(str(rest[0].get("id", "")) if not rest.is_empty() else "")


func ask_delete() -> TConfirmDialog:
	var region: Dictionary = TRegions.region(current, data)
	var d: TConfirmDialog = TConfirmDialog.ask(self, tr("APP_REGIONS_DELETE"), tr("APP_REGIONS_DELETE_ASK").format({"region": str(region.get("name", ""))}), tr("APP_REGIONS_DELETE"), true)
	d.confirmed.connect(delete_region)
	return d


func _write() -> void:
	TRegions.write(project_dir, data)
	changed.emit()


func _list_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(_mark(&"pin"))
	var title: Label = TUi.label("APP_REGIONS_TAB", TTokens.CARD_TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var add: Button = TUi.button("APP_REGIONS_NEW", TTokens.SECONDARY_BUTTON, &"plus")
	add.pressed.connect(func() -> void: new_region())
	head.add_child(add)
	box.add_child(head)
	list = ItemList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	list.item_selected.connect(func(i: int) -> void: show_region(_ids[i]))
	box.add_child(list)
	var card: PanelContainer = _card(box)
	card.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	return card


func _refresh_list() -> void:
	list.clear()
	_ids = PackedStringArray()
	for region: Dictionary in TRegions.regions(data):
		var count: int = (region.get("maps", []) as Array).size()
		list.add_item("%s  (%d)" % [str(region.get("name", "")), count])
		_ids.append(str(region.get("id", "")))
		if _ids[-1] == current:
			list.select(list.item_count - 1)


func _build_sheet() -> void:
	for child: Node in _sheet.get_children():
		_sheet.remove_child(child)
		child.queue_free()
	checks.clear()
	search = null
	var region: Dictionary = TRegions.region(current, data)
	if region.is_empty():
		var empty: TEmptyState = TEmptyState.new()
		empty.icon_name = &"pin"
		empty.title = "APP_REGIONS_EMPTY_TITLE"
		empty.message = "APP_REGIONS_EMPTY_MESSAGE"
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_sheet.add_child(empty)
		return
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(_mark(&"pin"))
	var head_title: Label = TUi.label("APP_REGIONS_REGION", TTokens.CARD_TITLE)
	head_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_title)
	var delete: Button = TUi.button("APP_REGIONS_DELETE", TTokens.SECONDARY_BUTTON, &"trash")
	delete.pressed.connect(ask_delete)
	head.add_child(delete)
	box.add_child(head)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	grid.add_child(TUi.label("APP_REGIONS_NAME", TTokens.FIELD_LABEL))
	name_field = LineEdit.new()
	name_field.text = str(region.get("name", ""))
	name_field.custom_minimum_size = Vector2(260, 0)
	name_field.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_field.text_submitted.connect(set_region_name)
	name_field.focus_exited.connect(func() -> void: set_region_name(name_field.text))
	grid.add_child(name_field)
	for field: Dictionary in fields:
		grid.add_child(TUi.label(str(field.get("label", "")), TTokens.FIELD_LABEL))
		grid.add_child(_field_control(field, region))
	box.add_child(grid)
	for field: Dictionary in fields:
		if field.has("hint"):
			box.add_child(TUi.wrapped_label(str(field["hint"]), TTokens.CAPTION))
	_sheet.add_child(_card(box, TTokens.SPACE_M))
	_sheet.add_child(_maps_card())


func _field_control(field: Dictionary, region: Dictionary) -> Control:
	var options: OptionButton = OptionButton.new()
	options.custom_minimum_size = Vector2(260, 0)
	var values: PackedStringArray = PackedStringArray()
	for option: Variant in field.get("options", []):
		values.append(str((option as Array)[0]))
		options.add_item(str((option as Array)[1]))
	options.select(maxi(values.find(str(region.get(str(field["key"]), ""))), 0))
	options.item_selected.connect(func(i: int) -> void: set_region_field(str(field["key"]), values[i]))
	return options


func _maps_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(_mark(&"map"))
	head.add_child(TUi.label("APP_REGIONS_MAPS", TTokens.CARD_TITLE))
	box.add_child(head)
	box.add_child(TUi.wrapped_label("APP_REGIONS_MAPS_HINT", TTokens.CAPTION))
	var tools: HFlowContainer = HFlowContainer.new()
	tools.add_theme_constant_override("h_separation", TTokens.SPACE_S)
	tools.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	search = LineEdit.new()
	search.placeholder_text = "APP_REGIONS_SEARCH"
	search.right_icon = TIcons.texture(&"search", 16)
	search.clear_button_enabled = true
	search.custom_minimum_size = Vector2(220, 0)
	search.text_changed.connect(func(_t: String) -> void: _fill_maps())
	tools.add_child(search)
	var check_all: Button = TUi.button("APP_REGIONS_CHECK_SHOWN", TTokens.SECONDARY_BUTTON, &"check")
	check_all.pressed.connect(func() -> void: set_maps(shown_maps(), true))
	tools.add_child(check_all)
	var uncheck_all: Button = TUi.button("APP_REGIONS_UNCHECK_SHOWN", TTokens.SECONDARY_BUTTON, &"minus")
	uncheck_all.pressed.connect(func() -> void: set_maps(shown_maps(), false))
	tools.add_child(uncheck_all)
	var groups: Array[Dictionary] = map_groups()
	if not groups.is_empty():
		var group_pick: OptionButton = OptionButton.new()
		group_pick.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		group_pick.add_item(tr("APP_REGIONS_ADD_GROUP"))
		for group: Dictionary in groups:
			group_pick.add_item(str(group.get("name", "")))
		group_pick.item_selected.connect(func(i: int) -> void:
			if i > 0:
				add_group(group_pick.get_item_text(i)))
		tools.add_child(group_pick)
	box.add_child(tools)
	_map_box = TUi.vbox(0)
	box.add_child(_map_box)
	_fill_maps()
	return _card(box, TTokens.SPACE_M)


func _fill_maps() -> void:
	if _map_box == null:
		return
	for child: Node in _map_box.get_children():
		_map_box.remove_child(child)
		child.queue_free()
	checks.clear()
	for res_path: String in shown_maps():
		var row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
		var check: CheckBox = CheckBox.new()
		check.text = res_path.get_file().get_basename()
		check.tooltip_text = res_path
		check.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var other: Dictionary = TRegions.of_map(res_path, data)
		check.button_pressed = str(other.get("id", "")) == current
		check.toggled.connect(func(on: bool) -> void: set_maps(PackedStringArray([res_path]), on))
		row.add_child(check)
		if not other.is_empty() and str(other.get("id", "")) != current:
			var tag: Label = TUi.label(str(other.get("name", "")), TTokens.CAPTION)
			tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			row.add_child(tag)
		_map_box.add_child(row)
		checks[res_path] = check


func _mark(icon: StringName) -> TextureRect:
	var mark: TextureRect = TextureRect.new()
	mark.texture = TIcons.texture(icon)
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	return mark


func _card(content: Control, padding: int = TTokens.SPACE_S) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = TTokens.CARD_FLUSH
	var inner: MarginContainer = TUi.margin(padding)
	card.add_child(inner)
	inner.add_child(content)
	return card
