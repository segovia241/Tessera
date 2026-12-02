class_name TMapTree
extends VBoxContainer
## The map editor's map list as a tree with three views:
## - By kind: from each map's properties (`kind`): towns and cities, routes, caves, underwater, other;
##   an indoor map hangs under the map its warps lead out to (a house under its town, its upstairs
##   under the house), the indoor maps that lead nowhere outside apart.
## - Groups: groups made by hand, as porymap's map groups, kept in the project's
##   `data/map_groups.json` (`{"groups": [{"name": ..., "maps": [res paths]}]}`); right click a map
##   to move it to a group or start one with it, a group to rename or delete it. A map is also moved
##   by dragging it onto a group (its heading or any of its maps; No group takes it out), or with the
##   Group picker under the tree, which shows the open map's group (No group, each group, New group…).
## - Folders: the project's folders.
## - Regions: the project's regions (`TRegions`, `data/regions.json`) with their maps, and the maps in
##   none; right click a map in no region to put it in one, or one in a region to take it out (a map
##   is never moved from one region to another). In the Groups view a group's menu puts every map of
##   the group that is in no region in a region at once.
## A filter keeps the maps whose name or path holds its text (and what they hang under). Choosing a
## map emits `map_chosen`.

signal map_chosen(res_path: String)
## Delete map was chosen in a map's menu (`TMapDelete`; the editor asks first).
signal delete_requested(res_path: String)

enum View { KIND, GROUPS, FOLDERS, REGIONS }

const GROUPS_FILE: String = "data/map_groups.json"
## The kinds' sections (`TMapProperties.Kind` values), in order.
const KIND_SECTIONS: Array[Array] = [
	["APP_MAPS_TOWNS", [1, 2], &"city"],
	["APP_MAPS_ROUTES", [3, 6], &"route"],
	["APP_MAPS_CAVES", [4], &"cave"],
	["APP_MAPS_UNDERWATER", [5], &"water"],
	["APP_MAPS_INDOORS", [7], &"house"],
	["APP_MAPS_OTHER", [0], &"map"],
]
## Each kind's icon on its maps (`TMapProperties.Kind` value to icon).
const KIND_ICONS: Dictionary[int, StringName] = {0: &"map", 1: &"house", 2: &"city", 3: &"route", 4: &"cave", 5: &"water", 6: &"route", 7: &"house"}
const ICON_SIZE: int = 16
const KIND_INDOOR: int = 7
const MENU_NEW_GROUP: int = 1000
const MENU_UNGROUP: int = 1001
const MENU_RENAME_GROUP: int = 1002
const MENU_DELETE_GROUP: int = 1003
const MENU_NO_REGION: int = 1004
const MENU_DELETE_MAP: int = 1005
## Menu ids of the regions: this plus the region's index.
const MENU_REGION: int = 2000

## The view shown, kept while the app runs.
static var shown_view: View = View.KIND

var project_dir: String = ""
var maps: PackedStringArray = PackedStringArray()
var current: String = ""
var views: TSegmented
var filter: LineEdit
var tree: Tree
## Under the tree in the Groups view: the open map's group, to move it.
var group_bar: VBoxContainer
var group_picker: OptionButton
## Each map's kind and where its warps lead, read from its file.
var _info: Dictionary[String, Dictionary] = {}
var _groups: Array[Dictionary] = []
var _regions: Dictionary = {}
var _listed: PackedStringArray = PackedStringArray()
var _filling: bool = false
var _menu_target: TreeItem = null


func _init() -> void:
	add_theme_constant_override("separation", TTokens.SPACE_XS)
	views = TSegmented.new()
	views.compact = true
	views.options = PackedStringArray(["APP_MAPS_VIEW_KIND", "APP_MAPS_VIEW_GROUPS", "APP_MAPS_VIEW_FOLDERS", "APP_MAPS_VIEW_REGIONS"])
	views.selected = int(shown_view)
	views.selected_changed.connect(func(index: int) -> void: set_view(index as View))
	add_child(views)
	filter = LineEdit.new()
	filter.placeholder_text = "APP_EDITOR_FILTER_MAPS"
	filter.clear_button_enabled = true
	filter.right_icon = TIcons.texture(&"search", ICON_SIZE)
	filter.text_changed.connect(func(_t: String) -> void: refresh())
	add_child(filter)
	tree = Tree.new()
	tree.hide_root = true
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tree.allow_rmb_select = true
	tree.add_theme_constant_override("icon_max_width", ICON_SIZE)
	tree.add_theme_constant_override("draw_guides", 0)
	tree.item_selected.connect(_on_selected)
	tree.item_mouse_selected.connect(_on_mouse_selected)
	tree.set_drag_forwarding(_drag_data, _can_drop, _drop)
	add_child(tree)
	group_bar = TUi.vbox(TTokens.SPACE_XS)
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	row.add_child(TUi.label("APP_MAPS_GROUP_OF_MAP", TTokens.FIELD_LABEL))
	group_picker = OptionButton.new()
	group_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group_picker.fit_to_longest_item = false
	group_picker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	group_picker.item_selected.connect(_on_group_picked)
	row.add_child(group_picker)
	group_bar.add_child(row)
	group_bar.add_child(TUi.wrapped_label("APP_MAPS_DRAG_HINT", TTokens.CAPTION))
	add_child(group_bar)



## Shows the maps of a project (their `res://` paths), the one open marked.
func show_maps(p_project_dir: String, p_maps: PackedStringArray, p_current: String = "") -> void:
	project_dir = p_project_dir
	maps = p_maps
	current = p_current
	_info.clear()
	for res_path: String in maps:
		_info[res_path] = read_info(project_dir, res_path)
	_groups = load_groups(project_dir)
	_regions = TRegions.read(project_dir)
	refresh()


## Reads the regions again (they changed) and shows them.
func refresh_regions() -> void:
	_regions = TRegions.read(project_dir)
	refresh()


## Puts the maps `paths` that are in no region in the region `id`, or with "" takes them out of
## theirs, and writes the regions (a map is never moved from one region to another).
func move_to_region(paths: PackedStringArray, id: String) -> void:
	for res_path: String in paths:
		if id.is_empty() or TRegions.of_map(res_path, _regions).is_empty():
			TRegions.set_map(_regions, res_path, id)
	TRegions.write(project_dir, _regions)
	refresh()


func set_view(value: View) -> void:
	shown_view = value
	if views.selected != int(value):
		views.selected = int(value)
	refresh()


## Marks the open map.
func set_current(res_path: String) -> void:
	current = res_path
	refresh.call_deferred()


## The maps listed now, in the tree's order.
func listed_maps() -> PackedStringArray:
	return _listed


## Builds the tree again for the view and the filter.
func refresh() -> void:
	if tree == null:
		return
	_filling = true
	tree.clear()
	_listed = PackedStringArray()
	group_bar.visible = shown_view == View.GROUPS
	_fill_group_picker()
	var root: TreeItem = tree.create_item()
	var shown: Dictionary[String, bool] = _matching()
	match shown_view:
		View.KIND:
			_fill_by_kind(root, shown)
		View.GROUPS:
			_fill_groups(root, shown)
		View.FOLDERS:
			_fill_folders(root, shown)
		View.REGIONS:
			_fill_regions(root, shown)
	_filling = false


func _matching() -> Dictionary[String, bool]:
	var needle: String = filter.text.strip_edges().to_lower()
	var out: Dictionary[String, bool] = {}
	for res_path: String in maps:
		if needle.is_empty() or res_path.to_lower().contains(needle) or pretty_name(res_path).to_lower().contains(needle):
			out[res_path] = true
	return out


## The map a map hangs under in the By kind view ("" for none): an indoor map's first warp out to a
## map that is not indoors, else to an indoor map that has one (the upstairs of a house).
## A map's kind (`TMapProperties.Kind` value, 0 when it has none), as read by `show_maps`.
func kind_of(res_path: String) -> int:
	return int((_info.get(res_path, {}) as Dictionary).get("kind", 0))


func parent_of(res_path: String) -> String:
	var info: Dictionary = _info.get(res_path, {})
	if int(info.get("kind", 0)) != KIND_INDOOR:
		return ""
	var outside: String = _outside_of(res_path)
	if not outside.is_empty():
		return outside
	for target: String in info.get("warps", PackedStringArray()) as PackedStringArray:
		if target != res_path and _info.has(target) and not _outside_of(target).is_empty():
			return target
	return ""


func _outside_of(res_path: String) -> String:
	for target: String in (_info.get(res_path, {}) as Dictionary).get("warps", PackedStringArray()) as PackedStringArray:
		if target != res_path and _info.has(target) and int(_info[target].get("kind", 0)) != KIND_INDOOR:
			return target
	return ""


func _fill_by_kind(root: TreeItem, shown: Dictionary[String, bool]) -> void:
	var children: Dictionary[String, PackedStringArray] = {}
	var wanted: Dictionary[String, bool] = {}
	for res_path: String in maps:
		var parent: String = parent_of(res_path)
		if not parent.is_empty():
			if not children.has(parent):
				children[parent] = PackedStringArray()
			children[parent].append(res_path)
		if shown.has(res_path):
			var at: String = res_path
			while not at.is_empty() and not wanted.has(at):
				wanted[at] = true
				at = parent_of(at)
	for section: Array in KIND_SECTIONS:
		var heading: TreeItem = null
		for res_path: String in maps:
			if not wanted.has(res_path) or not parent_of(res_path).is_empty():
				continue
			if not (section[1] as Array).has(int(_info[res_path].get("kind", 0))):
				continue
			if heading == null:
				heading = _heading(root, tr(str(section[0])).to_upper(), section[2] as StringName)
			_add_with_children(heading, res_path, children, wanted)


func _add_with_children(parent: TreeItem, res_path: String, children: Dictionary[String, PackedStringArray], wanted: Dictionary[String, bool]) -> void:
	var top: String = parent_of(res_path)
	while not parent_of(top).is_empty():
		top = parent_of(top)
	var item: TreeItem = _map_item(parent, res_path, top)
	for child: String in children.get(res_path, PackedStringArray()):
		if wanted.has(child):
			_add_with_children(item, child, children, wanted)


func _fill_groups(root: TreeItem, shown: Dictionary[String, bool]) -> void:
	var grouped: Dictionary[String, bool] = {}
	for group: Dictionary in _groups:
		var heading: TreeItem = _heading(root, str(group.get("name", "")), &"folder")
		heading.set_metadata(0, {"group": str(group.get("name", ""))})
		for res_path: String in group.get("maps", []) as Array:
			grouped[res_path] = true
			if shown.has(res_path) and maps.has(res_path):
				_map_item(heading, res_path, "")
	var loose: TreeItem = null
	for res_path: String in maps:
		if grouped.has(res_path) or not shown.has(res_path):
			continue
		if loose == null:
			loose = _heading(root, tr("APP_MAPS_NO_GROUP"), &"folder")
		_map_item(loose, res_path, "")


func _fill_regions(root: TreeItem, shown: Dictionary[String, bool]) -> void:
	var placed: Dictionary[String, bool] = {}
	for region: Dictionary in TRegions.regions(_regions):
		var heading: TreeItem = _heading(root, str(region.get("name", "")), &"pin")
		for res_path: String in region.get("maps", []) as Array:
			placed[res_path] = true
			if shown.has(res_path) and maps.has(res_path):
				_map_item(heading, res_path, "")
	var loose: TreeItem = null
	for res_path: String in maps:
		if placed.has(res_path) or not shown.has(res_path):
			continue
		if loose == null:
			loose = _heading(root, tr("APP_MAPS_NO_REGION"), &"pin")
		_map_item(loose, res_path, "")


func _fill_folders(root: TreeItem, shown: Dictionary[String, bool]) -> void:
	var folders: Dictionary[String, TreeItem] = {"": root}
	for res_path: String in maps:
		if not shown.has(res_path):
			continue
		var folder: String = res_path.trim_prefix("res://").get_base_dir()
		var parent: TreeItem = _folder(folders, folder)
		var item: TreeItem = _map_item(parent, res_path, "")
		item.set_text(0, res_path.get_file().get_basename())


func _folder(folders: Dictionary[String, TreeItem], folder: String) -> TreeItem:
	if folders.has(folder):
		return folders[folder]
	var parent: TreeItem = _folder(folders, folder.get_base_dir() if folder.contains("/") else "")
	var item: TreeItem = _heading(parent, folder.get_file() + "/", &"folder")
	folders[folder] = item
	return item


func _heading(parent: TreeItem, title: String, icon: StringName = &"") -> TreeItem:
	var item: TreeItem = tree.create_item(parent)
	item.set_text(0, title)
	if not icon.is_empty():
		item.set_icon(0, TIcons.texture(icon, ICON_SIZE))
		item.set_icon_modulate(0, Color(1, 1, 1, 0.75))
	item.set_selectable(0, false)
	item.set_custom_color(0, get_theme_color(&"text_secondary", TTokens.COLORS_TYPE) if has_theme_color(&"text_secondary", TTokens.COLORS_TYPE) else Color(0.7, 0.7, 0.7))
	return item


func _map_item(parent: TreeItem, res_path: String, under: String) -> TreeItem:
	var item: TreeItem = tree.create_item(parent)
	item.set_text(0, pretty_name(res_path, under))
	item.set_icon(0, TIcons.texture(KIND_ICONS.get(int((_info.get(res_path, {}) as Dictionary).get("kind", 0)), &"map"), ICON_SIZE))
	item.set_icon_modulate(0, Color(1, 1, 1, 0.75))
	item.set_tooltip_text(0, res_path)
	item.set_metadata(0, res_path)
	_listed.append(res_path)
	if res_path == current:
		item.select(0)
		_scroll_to_selected.call_deferred()
	return item


func _scroll_to_selected() -> void:
	var selected: TreeItem = tree.get_selected()
	if selected != null:
		tree.scroll_to_item(selected)


## A map's name to show: its file name in words, without the part it shares with the outside map
## it hangs under ("oldale_town_mart" under "oldale_town": "Mart"), floors as "1F".
static func pretty_name(res_path: String, under: String = "") -> String:
	var base: String = res_path.get_file().get_basename()
	var prefix: String = under.get_file().get_basename() + "_" if not under.is_empty() else ""
	if not prefix.is_empty() and base.begins_with(prefix) and base.length() > prefix.length():
		base = base.substr(prefix.length())
	var words: PackedStringArray = base.capitalize().split(" ")
	for i: int in words.size():
		if words[i].length() > 1 and words[i].ends_with("f") and words[i].left(-1).is_valid_int():
			words[i] = words[i].to_upper()
	return " ".join(words)


## A map's kind (`TMapProperties.Kind`, 0 when it has none) and the maps its warps lead to.
static func read_info(p_project_dir: String, res_path: String) -> Dictionary:
	var out: Dictionary = {"kind": 0, "warps": PackedStringArray()}
	var content: TGodotText = TGodotText.open(TGodotText.project_file(p_project_dir, res_path))
	if content == null:
		return out
	var nodes: Array[TGodotText.Section] = content.of_kind("node")
	if nodes.is_empty():
		return out
	var properties: TGodotText.Section = content.sub_resource(TGodotText.reference_id(nodes[0].property("properties")))
	if properties != null:
		out["kind"] = properties.property("kind", "0").to_int()
	var warps: PackedStringArray = PackedStringArray()
	for node: TGodotText.Section in nodes:
		var target: String = TGodotText.string_value(node.property("target_map", ""))
		if node.attribute("parent") == "." and target.begins_with("res://") and not warps.has(target):
			warps.append(target)
	out["warps"] = warps
	return out


static func load_groups(p_project_dir: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var file: String = p_project_dir.path_join(GROUPS_FILE)
	if not FileAccess.file_exists(file):
		return out
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	if parsed is Dictionary:
		for group: Variant in (parsed as Dictionary).get("groups", []) as Array:
			if group is Dictionary:
				out.append(group as Dictionary)
	return out


func save_groups() -> Error:
	var file: String = project_dir.path_join(GROUPS_FILE)
	DirAccess.make_dir_recursive_absolute(file.get_base_dir())
	var out: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	if out == null:
		return FileAccess.get_open_error()
	out.store_string(JSON.stringify({"groups": _groups}, "\t"))
	out.close()
	return OK


func groups() -> Array[Dictionary]:
	return _groups


## Puts a map in a group ("" takes it out of every group), making the group when it is new.
func move_to_group(res_path: String, group_name: String) -> void:
	for group: Dictionary in _groups:
		(group["maps"] as Array).erase(res_path)
	if not group_name.is_empty():
		var target: Dictionary = _group(group_name)
		if target.is_empty():
			target = {"name": group_name, "maps": []}
			_groups.append(target)
		(target["maps"] as Array).append(res_path)
	save_groups()
	refresh()


func rename_group(old_name: String, new_name: String) -> bool:
	var group: Dictionary = _group(old_name)
	if group.is_empty() or new_name.strip_edges().is_empty() or not _group(new_name).is_empty():
		return false
	group["name"] = new_name.strip_edges()
	save_groups()
	refresh()
	return true


func delete_group(group_name: String) -> void:
	_groups = _groups.filter(func(group: Dictionary) -> bool: return str(group.get("name", "")) != group_name)
	save_groups()
	refresh()


func _group(group_name: String) -> Dictionary:
	for group: Dictionary in _groups:
		if str(group.get("name", "")) == group_name:
			return group
	return {}


## Asks a group's name: a new group (with `maps_in` in it), or `renaming` renamed.
func ask_group_name(renaming: String, maps_in: PackedStringArray) -> TDialog:
	var dialog: TDialog = TDialog.new()
	dialog.title = "APP_MAPS_RENAME_GROUP" if not renaming.is_empty() else "APP_MAPS_NEW_GROUP"
	var field: LineEdit = LineEdit.new()
	field.text = renaming
	field.placeholder_text = "APP_MAPS_GROUP_NAME"
	dialog.content.add_child(field)
	dialog.add_action("UI_CANCEL", TTokens.SECONDARY_BUTTON, true)
	dialog.add_action("APP_EDITOR_APPLY", TTokens.PRIMARY_BUTTON).pressed.connect(func() -> void:
		var group_name: String = field.text.strip_edges()
		if group_name.is_empty() or (group_name != renaming and not _group(group_name).is_empty()):
			return
		if not renaming.is_empty():
			rename_group(renaming, group_name)
		elif maps_in.is_empty():
			_groups.append({"name": group_name, "maps": []})
			save_groups()
			refresh()
		else:
			for res_path: String in maps_in:
				move_to_group(res_path, group_name)
		dialog.close())
	dialog.open(self)
	field.grab_focus.call_deferred()
	return dialog


func _on_selected() -> void:
	if _filling:
		return
	var item: TreeItem = tree.get_selected()
	var res_path: Variant = item.get_metadata(0) if item != null else null
	if res_path is String and not (res_path as String).is_empty():
		map_chosen.emit(res_path as String)


## The group a map is in ("" for none).
func group_of(res_path: String) -> String:
	for group: Dictionary in _groups:
		if (group.get("maps", []) as Array).has(res_path):
			return str(group.get("name", ""))
	return ""


## The picker's choices: No group, each group, New group…; the open map's group chosen.
func _fill_group_picker() -> void:
	group_picker.clear()
	group_picker.add_item(tr("APP_MAPS_NO_GROUP"))
	for group: Dictionary in _groups:
		group_picker.add_item(str(group.get("name", "")))
	group_picker.add_item(tr("APP_MAPS_NEW_GROUP_ELLIPSIS"))
	var in_group: String = group_of(current)
	var chosen: int = 0
	for i: int in _groups.size():
		if str(_groups[i].get("name", "")) == in_group:
			chosen = i + 1
	group_picker.select(chosen)
	group_picker.disabled = current.is_empty()


func _on_group_picked(index: int) -> void:
	if current.is_empty():
		return
	if index == 0:
		move_to_group(current, "")
	elif index > _groups.size():
		_fill_group_picker()
		ask_group_name("", PackedStringArray([current]))
	else:
		move_to_group(current, str(_groups[index - 1].get("name", "")))


## Dragging a map in the Groups view.
func _drag_data(at: Vector2) -> Variant:
	if shown_view != View.GROUPS:
		return null
	var item: TreeItem = tree.get_item_at_position(at)
	var res_path: Variant = item.get_metadata(0) if item != null else null
	if not res_path is String or (res_path as String).is_empty():
		return null
	var preview: Label = TUi.label(item.get_text(0), TTokens.BODY_STRONG)
	preview.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tree.set_drag_preview(preview)
	tree.drop_mode_flags = Tree.DROP_MODE_ON_ITEM
	return {"tessera_map": res_path}


func _can_drop(at: Vector2, data: Variant) -> bool:
	return data is Dictionary and (data as Dictionary).has("tessera_map") and drop_group(at) != null


func _drop(at: Vector2, data: Variant) -> void:
	var target: Variant = drop_group(at)
	tree.drop_mode_flags = Tree.DROP_MODE_DISABLED
	if target != null:
		move_to_group(str((data as Dictionary)["tessera_map"]), str(target))


## The group a drop at `at` puts a map in: a group heading's, a map's own group, "" on No group; null
## outside the Groups view or off the rows.
func drop_group(at: Vector2) -> Variant:
	if shown_view != View.GROUPS:
		return null
	var item: TreeItem = tree.get_item_at_position(at)
	while item != null:
		var meta: Variant = item.get_metadata(0)
		if meta is Dictionary:
			return str((meta as Dictionary).get("group", ""))
		if meta == null and item.get_parent() == tree.get_root():
			return ""
		item = item.get_parent()
	return null


## Right click in the Groups view: a map's menu (move to a group, a new group with it, out of its
## group) or a group's (rename, delete, put its maps in a region). In the Regions view a map's menu
## moves it to a region or out of every region. In every view a map's menu ends with Delete map.
func _on_mouse_selected(_at: Vector2, button: int) -> void:
	if button != MOUSE_BUTTON_RIGHT:
		return
	_menu_target = tree.get_selected()
	if _menu_target == null:
		return
	var meta: Variant = _menu_target.get_metadata(0)
	var menu: PopupMenu = PopupMenu.new()
	var regions: Array[Dictionary] = TRegions.regions(_regions)
	if shown_view == View.REGIONS:
		if not meta is String:
			menu.queue_free()
			return
		if TRegions.of_map(meta as String, _regions).is_empty():
			for i: int in regions.size():
				menu.add_item(tr("APP_MAPS_MOVE_TO_REGION").format({"region": str(regions[i].get("name", ""))}), MENU_REGION + i)
		else:
			menu.add_item(tr("APP_MAPS_NO_REGION_ACTION"), MENU_NO_REGION)
	elif meta is String and shown_view == View.GROUPS:
		for i: int in _groups.size():
			menu.add_item(tr("APP_MAPS_MOVE_TO").format({"group": str(_groups[i].get("name", ""))}), i)
		menu.add_item(tr("APP_MAPS_NEW_GROUP_WITH"), MENU_NEW_GROUP)
		menu.add_item(tr("APP_MAPS_UNGROUP"), MENU_UNGROUP)
	elif meta is Dictionary and shown_view == View.GROUPS:
		menu.add_item(tr("APP_MAPS_RENAME_GROUP"), MENU_RENAME_GROUP)
		menu.add_item(tr("APP_MAPS_DELETE_GROUP"), MENU_DELETE_GROUP)
		for i: int in regions.size():
			menu.add_item(tr("APP_MAPS_GROUP_TO_REGION").format({"region": str(regions[i].get("name", ""))}), MENU_REGION + i)
	elif not meta is String:
		menu.queue_free()
		return
	if meta is String:
		if menu.item_count > 0:
			menu.add_separator()
		menu.add_item(tr("APP_MAPS_DELETE_MAP"), MENU_DELETE_MAP)
	menu.id_pressed.connect(_on_menu.bind(meta))
	menu.popup_hide.connect(menu.queue_free)
	add_child(menu)
	menu.popup(Rect2i(Vector2i(get_global_mouse_position()) + get_window().position, Vector2i.ZERO))


func _on_menu(id: int, meta: Variant) -> void:
	var regions: Array[Dictionary] = TRegions.regions(_regions)
	if id >= MENU_REGION and id - MENU_REGION < regions.size() or id == MENU_NO_REGION:
		var region_id: String = str(regions[id - MENU_REGION].get("id", "")) if id != MENU_NO_REGION else ""
		var paths: PackedStringArray = PackedStringArray([meta as String]) if meta is String \
			else PackedStringArray(_group(str((meta as Dictionary).get("group", ""))).get("maps", []) as Array)
		move_to_region(paths, region_id)
		return
	if meta is String:
		var res_path: String = meta as String
		if id == MENU_DELETE_MAP:
			delete_requested.emit(res_path)
		elif id == MENU_NEW_GROUP:
			ask_group_name("", PackedStringArray([res_path]))
		elif id == MENU_UNGROUP:
			move_to_group(res_path, "")
		elif id >= 0 and id < _groups.size():
			move_to_group(res_path, str(_groups[id].get("name", "")))
	elif meta is Dictionary:
		var group_name: String = str((meta as Dictionary).get("group", ""))
		if id == MENU_RENAME_GROUP:
			ask_group_name(group_name, PackedStringArray())
		elif id == MENU_DELETE_GROUP:
			delete_group(group_name)
