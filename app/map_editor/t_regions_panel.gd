class_name TRegionsPanel
extends HBoxContainer
## The editor's Regions module: the project's regions (`TRegions`, `data/regions.json`) on the left
## (New region), the chosen one's name and the fields modules add (`TAppModule.region_fields`), and
## its maps. Regions modules need (`TAppModule.default_regions`: the Pokémon module's Alola, Galar,
## Hisui and Paldea, each evolving its own regional forms) are always there (`ensure_defaults`) and
## `fixed`: their name and fields cannot change and they cannot be deleted; only their maps.
##
## The maps are a tree with a check on each map, grouped as the map list groups them (by kind, with
## each indoor map under the map it leads out to; by map group; by folder), with a filter. Checking a
## heading or a map with others under it checks all of them. A map is in one region: a map already in
## another shows that region's name and cannot be checked here (take it out of its region first).
## Every change is written at once.

## A region's data changed (written).
signal changed

enum Group { KIND, GROUPS, FOLDERS }

const LIST_WIDTH: int = 260
const GROUPS_FILE: String = "data/map_groups.json"
const FIXED: String = "fixed"
const ICON_SIZE: int = 16

## The grouping of the map tree, kept while the app runs.
static var grouping: Group = Group.KIND

var project_dir: String = ""
var fields: Array[Dictionary] = []
var data: Dictionary = {}
## The id of the region shown ("" when there is none).
var current: String = ""
var maps: PackedStringArray = PackedStringArray()
var list: ItemList = null
var search: LineEdit = null
var name_field: LineEdit = null
var map_tree: Tree = null
var _ids: PackedStringArray = PackedStringArray()
var _sheet: VBoxContainer = null
var _layout: TMapTree = null
var _items: Dictionary[String, TreeItem] = {}
var _filling: bool = false


func _init(p_project_dir: String = "", p_fields: Array[Dictionary] = [], defaults: Array[Dictionary] = []) -> void:
	project_dir = p_project_dir
	fields = p_fields
	add_theme_constant_override("separation", TTokens.SPACE_M)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	ensure_defaults(project_dir, defaults)
	data = TRegions.read(project_dir)
	maps = TEditorMap.list(project_dir)
	_layout = TMapTree.new()
	_layout.show_maps(project_dir, maps)
	add_child(_list_card())
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	_sheet = TUi.vbox(TTokens.SPACE_M)
	_sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(_sheet)
	var all: Array[Dictionary] = TRegions.regions(data)
	show_region(str(all[0].get("id", "")) if not all.is_empty() else "")


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _layout != null:
		_layout.free()


## Adds to a project's regions those `defaults` it lacks, and makes each fixed with the defaults'
## fields (its maps are kept). Writes the file only when something changed.
static func ensure_defaults(p_project_dir: String, defaults: Array[Dictionary]) -> void:
	if defaults.is_empty():
		return
	var found: Dictionary = TRegions.read(p_project_dir)
	var changed_any: bool = false
	for wanted: Dictionary in defaults:
		var region: Dictionary = TRegions.region(str(wanted.get("id", "")), found)
		if region.is_empty():
			region = {"maps": []}
			(found["regions"] as Array).append(region)
		for key: Variant in wanted:
			if region.get(key) != wanted[key]:
				region[key] = wanted[key]
				changed_any = true
		if not bool(region.get(FIXED, false)):
			region[FIXED] = true
			changed_any = true
	if changed_any:
		TRegions.write(p_project_dir, found)


## Whether a region is one a module needs (not deletable, fields fixed).
static func is_fixed(region: Dictionary) -> bool:
	return bool(region.get(FIXED, false))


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


## Renames the region shown (not a fixed one).
func set_region_name(region_name: String) -> void:
	var region: Dictionary = TRegions.region(current, data)
	if region.is_empty() or is_fixed(region) or region_name.strip_edges().is_empty():
		return
	region["name"] = region_name.strip_edges()
	_write()
	_refresh_list()


## Sets a module's field on the region shown ("" removes it); a fixed region keeps its own.
func set_region_field(key: String, value: String) -> void:
	var region: Dictionary = TRegions.region(current, data)
	if region.is_empty() or is_fixed(region):
		return
	if value.is_empty():
		region.erase(key)
	else:
		region[key] = value
	_write()


## The region a map is in, {} for none.
func region_of(res_path: String) -> Dictionary:
	return TRegions.of_map(res_path, data)


## Whether `res_path` can be put in the region shown: in no region, or already in it.
func can_take(res_path: String) -> bool:
	var other: Dictionary = region_of(res_path)
	return other.is_empty() or str(other.get("id", "")) == current


## Puts `paths` in the region shown (`on`; maps of another region are left where they are) or takes
## them out of it.
func set_maps(paths: PackedStringArray, on: bool) -> void:
	if current.is_empty():
		return
	for res_path: String in paths:
		var in_it: bool = (TRegions.region(current, data).get("maps", []) as Array).has(res_path)
		if on and not in_it and can_take(res_path):
			TRegions.set_map(data, res_path, current)
		elif not on and in_it:
			TRegions.set_map(data, res_path, "")
	_write()
	_refresh_list()
	fill_maps()


## Puts every map of the map group `group_name` that is in no region in the region shown.
func add_group(group_name: String) -> void:
	for group: Dictionary in map_groups():
		if str(group.get("name", "")) == group_name:
			set_maps(PackedStringArray(group.get("maps", []) as Array), true)


## The project's map groups (the map list's Groups view).
func map_groups() -> Array[Dictionary]:
	return TMapTree.load_groups(project_dir)


## The maps the filter keeps (name or path holding its text).
func shown_maps() -> PackedStringArray:
	var needle: String = search.text.strip_edges().to_lower() if search != null else ""
	var out: PackedStringArray = PackedStringArray()
	for res_path: String in maps:
		if needle.is_empty() or res_path.to_lower().contains(needle):
			out.append(res_path)
	return out


## Groups the map tree (`Group`).
func set_grouping(value: Group) -> void:
	grouping = value
	fill_maps()


## The tree row of a map (null when the filter hides it).
func map_item(res_path: String) -> TreeItem:
	return _items.get(res_path)


## Deletes the region shown (not a fixed one; its maps are left in none).
func delete_region() -> void:
	if is_fixed(TRegions.region(current, data)):
		return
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
		list.add_item("%s  (%d)" % [str(region.get("name", "")), count], TIcons.texture(&"lock", ICON_SIZE) if is_fixed(region) else null)
		_ids.append(str(region.get("id", "")))
		if _ids[-1] == current:
			list.select(list.item_count - 1)


func _build_sheet() -> void:
	for child: Node in _sheet.get_children():
		_sheet.remove_child(child)
		child.queue_free()
	search = null
	map_tree = null
	_items.clear()
	var region: Dictionary = TRegions.region(current, data)
	if region.is_empty():
		var empty: TEmptyState = TEmptyState.new()
		empty.icon_name = &"pin"
		empty.title = "APP_REGIONS_EMPTY_TITLE"
		empty.message = "APP_REGIONS_EMPTY_MESSAGE"
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_sheet.add_child(empty)
		return
	var fixed: bool = is_fixed(region)
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(_mark(&"lock" if fixed else &"pin"))
	var head_title: Label = TUi.label("APP_REGIONS_REGION", TTokens.CARD_TITLE)
	head_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_title)
	if not fixed:
		var delete: Button = TUi.button("APP_REGIONS_DELETE", TTokens.SECONDARY_BUTTON, &"trash")
		delete.pressed.connect(ask_delete)
		head.add_child(delete)
	box.add_child(head)
	if fixed:
		box.add_child(TUi.wrapped_label("APP_REGIONS_FIXED_HINT", TTokens.CAPTION))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	grid.add_child(TUi.label("APP_REGIONS_NAME", TTokens.FIELD_LABEL))
	name_field = LineEdit.new()
	name_field.text = str(region.get("name", ""))
	name_field.custom_minimum_size = Vector2(260, 0)
	name_field.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_field.editable = not fixed
	name_field.text_submitted.connect(set_region_name)
	name_field.focus_exited.connect(func() -> void:
		if is_instance_valid(name_field):
			set_region_name(name_field.text))
	grid.add_child(name_field)
	for field: Dictionary in fields:
		grid.add_child(TUi.label(str(field.get("label", "")), TTokens.FIELD_LABEL))
		var control: OptionButton = _field_control(field, region)
		control.disabled = fixed
		grid.add_child(control)
	box.add_child(grid)
	for field: Dictionary in fields:
		if field.has("hint"):
			box.add_child(TUi.wrapped_label(str(field["hint"]), TTokens.CAPTION))
	_sheet.add_child(_card(box, TTokens.SPACE_M))
	_sheet.add_child(_maps_card())


func _field_control(field: Dictionary, region: Dictionary) -> OptionButton:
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
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(_mark(&"map"))
	head.add_child(TUi.label("APP_REGIONS_MAPS", TTokens.CARD_TITLE))
	box.add_child(head)
	box.add_child(TUi.wrapped_label("APP_REGIONS_MAPS_HINT", TTokens.CAPTION))
	var tools: HFlowContainer = HFlowContainer.new()
	tools.add_theme_constant_override("h_separation", TTokens.SPACE_S)
	tools.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	var groups: TSegmented = TSegmented.new()
	groups.compact = true
	groups.expand = false
	groups.options = PackedStringArray(["APP_MAPS_VIEW_KIND", "APP_MAPS_VIEW_GROUPS", "APP_MAPS_VIEW_FOLDERS"])
	groups.selected = int(grouping)
	groups.selected_changed.connect(func(i: int) -> void: set_grouping(i as Group))
	tools.add_child(groups)
	search = LineEdit.new()
	search.placeholder_text = "APP_REGIONS_SEARCH"
	search.right_icon = TIcons.texture(&"search", 16)
	search.clear_button_enabled = true
	search.custom_minimum_size = Vector2(220, 0)
	search.text_changed.connect(func(_t: String) -> void: fill_maps())
	tools.add_child(search)
	var check_all: Button = TUi.button("APP_REGIONS_CHECK_SHOWN", TTokens.SECONDARY_BUTTON, &"check")
	check_all.pressed.connect(func() -> void: set_maps(shown_maps(), true))
	tools.add_child(check_all)
	var uncheck_all: Button = TUi.button("APP_REGIONS_UNCHECK_SHOWN", TTokens.SECONDARY_BUTTON, &"minus")
	uncheck_all.pressed.connect(func() -> void: set_maps(shown_maps(), false))
	tools.add_child(uncheck_all)
	box.add_child(tools)
	map_tree = Tree.new()
	map_tree.hide_root = true
	map_tree.custom_minimum_size = Vector2(0, 420)
	map_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_tree.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	map_tree.columns = 2
	map_tree.set_column_expand(1, false)
	map_tree.set_column_custom_minimum_width(1, 140)
	map_tree.add_theme_constant_override("icon_max_width", ICON_SIZE)
	map_tree.item_edited.connect(_on_edited)
	box.add_child(map_tree)
	_check_icons.call_deferred(map_tree)
	fill_maps()
	var card: PanelContainer = _card(box, TTokens.SPACE_M)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return card


## Builds the map tree for the grouping and the filter.
func fill_maps() -> void:
	if map_tree == null:
		return
	_filling = true
	map_tree.clear()
	_items.clear()
	var root: TreeItem = map_tree.create_item()
	var wanted: Dictionary[String, bool] = {}
	for res_path: String in shown_maps():
		wanted[res_path] = true
	match grouping:
		Group.KIND:
			_fill_by_kind(root, wanted)
		Group.GROUPS:
			_fill_groups(root, wanted)
		Group.FOLDERS:
			_fill_folders(root, wanted)
	for item: TreeItem in root.get_children():
		_update_heading(item)
	_filling = false


func _fill_by_kind(root: TreeItem, wanted: Dictionary[String, bool]) -> void:
	var children: Dictionary[String, PackedStringArray] = {}
	var keep: Dictionary[String, bool] = {}
	for res_path: String in maps:
		var parent: String = _layout.parent_of(res_path)
		if not parent.is_empty():
			if not children.has(parent):
				children[parent] = PackedStringArray()
			children[parent].append(res_path)
		if wanted.has(res_path):
			var at: String = res_path
			while not at.is_empty() and not keep.has(at):
				keep[at] = true
				at = _layout.parent_of(at)
	for section: Array in TMapTree.KIND_SECTIONS:
		var heading: TreeItem = null
		for res_path: String in maps:
			if not keep.has(res_path) or not _layout.parent_of(res_path).is_empty() or not (section[1] as Array).has(_layout.kind_of(res_path)):
				continue
			if heading == null:
				heading = _heading(root, tr(str(section[0])), section[2] as StringName)
			_add_with_children(heading, res_path, children, keep, "")


func _add_with_children(parent: TreeItem, res_path: String, children: Dictionary[String, PackedStringArray], keep: Dictionary[String, bool], under: String) -> void:
	var item: TreeItem = _map_row(parent, res_path, TMapTree.pretty_name(res_path, under))
	for child: String in children.get(res_path, PackedStringArray()):
		if keep.has(child):
			_add_with_children(item, child, children, keep, res_path if under.is_empty() else under)


func _fill_groups(root: TreeItem, wanted: Dictionary[String, bool]) -> void:
	var grouped: Dictionary[String, bool] = {}
	for group: Dictionary in map_groups():
		var heading: TreeItem = null
		for res_path: String in group.get("maps", []) as Array:
			grouped[res_path] = true
			if wanted.has(res_path) and maps.has(res_path):
				if heading == null:
					heading = _heading(root, str(group.get("name", "")), &"folder")
				_map_row(heading, res_path, TMapTree.pretty_name(res_path))
	var loose: TreeItem = null
	for res_path: String in maps:
		if grouped.has(res_path) or not wanted.has(res_path):
			continue
		if loose == null:
			loose = _heading(root, tr("APP_MAPS_NO_GROUP"), &"folder")
		_map_row(loose, res_path, TMapTree.pretty_name(res_path))


func _fill_folders(root: TreeItem, wanted: Dictionary[String, bool]) -> void:
	var folders: Dictionary[String, TreeItem] = {}
	for res_path: String in maps:
		if not wanted.has(res_path):
			continue
		var folder: String = res_path.trim_prefix("res://").get_base_dir()
		if not folders.has(folder):
			folders[folder] = _heading(root, folder + "/", &"folder")
		_map_row(folders[folder], res_path, res_path.get_file().get_basename())


func _heading(parent: TreeItem, title: String, icon: StringName) -> TreeItem:
	var item: TreeItem = map_tree.create_item(parent)
	item.set_cell_mode(0, TreeItem.CELL_MODE_CHECK)
	item.set_editable(0, true)
	item.set_text(0, title)
	item.set_icon(0, TIcons.texture(icon, ICON_SIZE))
	item.set_metadata(0, "")
	return item


## A map's row: its check (disabled when it is in another region, whose name shows beside it).
func _map_row(parent: TreeItem, res_path: String, shown: String) -> TreeItem:
	var item: TreeItem = map_tree.create_item(parent)
	item.set_cell_mode(0, TreeItem.CELL_MODE_CHECK)
	item.set_text(0, shown)
	item.set_tooltip_text(0, res_path)
	item.set_icon(0, TIcons.texture(TMapTree.KIND_ICONS.get(_layout.kind_of(res_path), &"map"), ICON_SIZE))
	item.set_metadata(0, res_path)
	var other: Dictionary = region_of(res_path)
	var mine: bool = str(other.get("id", "")) == current
	item.set_checked(0, mine)
	item.set_editable(0, can_take(res_path))
	if not other.is_empty() and not mine:
		item.set_text(1, str(other.get("name", "")))
		item.set_custom_color(0, Color(1, 1, 1, 0.45))
		item.set_custom_color(1, Color(1, 1, 1, 0.55))
		item.set_icon(1, TIcons.texture(&"lock", ICON_SIZE))
	_items[res_path] = item
	return item


## A heading (or a map with maps under it) is checked when every map it holds that can be checked is.
func _update_heading(item: TreeItem) -> void:
	for child: TreeItem in item.get_children():
		_update_heading(child)
	if item.get_child_count() == 0:
		return
	var paths: PackedStringArray = _paths_under(item)
	var takeable: int = 0
	var checked: int = 0
	for res_path: String in paths:
		if can_take(res_path):
			takeable += 1
			if str(region_of(res_path).get("id", "")) == current:
				checked += 1
	if str(item.get_metadata(0)).is_empty():
		item.set_checked(0, takeable > 0 and checked == takeable)
		item.set_indeterminate(0, checked > 0 and checked < takeable)
		item.set_editable(0, takeable > 0)


## The maps of a row and every row under it.
func _paths_under(item: TreeItem) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var own: String = str(item.get_metadata(0))
	if not own.is_empty():
		out.append(own)
	for child: TreeItem in item.get_children():
		out.append_array(_paths_under(child))
	return out


func _on_edited() -> void:
	if _filling:
		return
	var item: TreeItem = map_tree.get_edited()
	if item == null:
		return
	set_maps(_paths_under(item), item.is_checked(0))


## The app's theme draws no empty box in trees: the tree takes the check boxes' own pictures (a
## heading partly checked shows the dimmed check).
func _check_icons(target: Tree) -> void:
	if not is_instance_valid(target):
		return
	for pair: Array in [["unchecked", "unchecked"], ["checked", "checked"], ["indeterminate", "checked_disabled"],
			["unchecked_disabled", "unchecked_disabled"], ["checked_disabled", "checked_disabled"]]:
		var icon: Texture2D = target.get_theme_icon(StringName(pair[1]), &"CheckBox")
		if icon != null and icon.get_width() > 1:
			target.add_theme_icon_override(StringName(pair[0]), icon)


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
