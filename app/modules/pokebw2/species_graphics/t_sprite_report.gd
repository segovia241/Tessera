class_name TSpriteReport
extends VBoxContainer
## Which sprites each species and form still lacks, each kind on its own: front, back, menu icon and
## overworld (walking), each normal and shiny (`COLUMNS`). A cell has the form's own file (the
## project's or Tessera's art), only one the game falls back to (another variant, or the species'
## for a form: "inherited") or none (`TSpeciesArt.has`, by file names only). Above the table: show
## the forms missing anything, everything, or the ones missing one kind; whether inherited counts as
## missing; a search; and how many lack each kind. Choosing a row emits `form_chosen` (the Creatures
## module opens its Graphics page).

## A row was chosen: the species or form's name.
signal form_chosen(form_name: String)

## The kinds checked, each [slot, shiny, title key].
const COLUMNS: Array[Array] = [
	[TSpeciesArt.Slot.FRONT, false, "APP_SPRITES_FRONT"], [TSpeciesArt.Slot.FRONT, true, "APP_SPRITES_FRONT_SHINY"],
	[TSpeciesArt.Slot.BACK, false, "APP_SPRITES_BACK"], [TSpeciesArt.Slot.BACK, true, "APP_SPRITES_BACK_SHINY"],
	[TSpeciesArt.Slot.ICON, false, "APP_SPRITES_ICON"], [TSpeciesArt.Slot.ICON, true, "APP_SPRITES_ICON_SHINY"],
	[TSpeciesArt.Slot.OVERWORLD, false, "APP_SPRITES_OVERWORLD"], [TSpeciesArt.Slot.OVERWORLD, true, "APP_SPRITES_OVERWORLD_SHINY"],
]
## The filter's first two choices; the rest are "missing COLUMNS[i]".
const SHOW_MISSING_ANY: int = 0
const SHOW_ALL: int = 1
const ICON_SIZE: int = 16

var project_dir: String = ""
## Every species and form: {name, base, num, has: PackedInt32Array (a `TSpeciesArt.Has` per column)}.
var rows: Array[Dictionary] = []
var shown: PackedStringArray = PackedStringArray()
var tree: Tree = null
var filter: OptionButton = null
var inherited_missing: CheckBox = null
var search: LineEdit = null
var summary: Label = null


func _init(p_project_dir: String = "") -> void:
	project_dir = p_project_dir
	add_theme_constant_override("separation", TTokens.SPACE_S)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var mark: TextureRect = TextureRect.new()
	mark.texture = TIcons.texture(&"image")
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(mark)
	var title: Label = TUi.label("APP_SPRITES_TITLE", TTokens.CARD_TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var again: Button = TUi.button("APP_SPRITES_SCAN", TTokens.SECONDARY_BUTTON, &"reset")
	again.pressed.connect(func() -> void:
		scan()
		refresh())
	head.add_child(again)
	add_child(head)
	var tools: HFlowContainer = HFlowContainer.new()
	tools.add_theme_constant_override("h_separation", TTokens.SPACE_S)
	tools.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	filter = OptionButton.new()
	filter.add_item(tr("APP_SPRITES_SHOW_MISSING"))
	filter.add_item(tr("APP_SPRITES_SHOW_ALL"))
	for column: Array in COLUMNS:
		filter.add_item(tr("APP_SPRITES_SHOW_LACKING").format({"kind": tr(str(column[2]))}))
	filter.item_selected.connect(func(_i: int) -> void: refresh())
	tools.add_child(filter)
	inherited_missing = CheckBox.new()
	inherited_missing.text = "APP_SPRITES_INHERITED_MISSING"
	inherited_missing.tooltip_text = "APP_SPRITES_INHERITED_HINT"
	inherited_missing.toggled.connect(func(_on: bool) -> void: refresh())
	tools.add_child(inherited_missing)
	search = LineEdit.new()
	search.placeholder_text = "APP_CREATURES_SEARCH"
	search.right_icon = TIcons.texture(&"search", 16)
	search.clear_button_enabled = true
	search.custom_minimum_size = Vector2(220, 0)
	search.text_changed.connect(func(_t: String) -> void: refresh())
	tools.add_child(search)
	add_child(tools)
	summary = TUi.wrapped_label("", TTokens.CAPTION)
	summary.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(summary)
	tree = Tree.new()
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree.hide_root = true
	tree.columns = COLUMNS.size() + 2
	tree.column_titles_visible = true
	tree.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tree.select_mode = Tree.SELECT_ROW
	tree.set_column_title(0, "#")
	tree.set_column_expand(0, false)
	tree.set_column_custom_minimum_width(0, 76)
	tree.set_column_title(1, tr("APP_SPRITES_SPECIES"))
	tree.set_column_expand(1, true)
	tree.set_column_custom_minimum_width(1, 170)
	for i: int in COLUMNS.size():
		tree.set_column_title(i + 2, tr(str(COLUMNS[i][2])))
		tree.set_column_title_tooltip_text(i + 2, tr(str(COLUMNS[i][2])))
		tree.set_column_expand(i + 2, false)
		tree.set_column_custom_minimum_width(i + 2, 78)
	tree.item_activated.connect(_on_activated)
	tree.item_mouse_selected.connect(func(_at: Vector2, button: int) -> void:
		if button == MOUSE_BUTTON_LEFT:
			_on_activated())
	add_child(tree)


## Looks at every species and form of the project (`TSpeciesArt.species_index`).
func scan() -> void:
	rows.clear()
	var art: TSpeciesArt = TSpeciesArt.new(project_dir)
	for entry: Variant in TSpeciesArt.species_index(project_dir):
		var base: String = str((entry as Dictionary).get("name", ""))
		for form: Variant in (entry as Dictionary).get("forms", []):
			var form_name: String = str((form as Dictionary).get("name", ""))
			art.set_species(form_name, base if base != form_name else "")
			var has: PackedInt32Array = PackedInt32Array()
			for column: Array in COLUMNS:
				has.append(int(art.has(column[0] as TSpeciesArt.Slot, bool(column[1]), false)))
			rows.append({"name": form_name, "base": base, "num": int((entry as Dictionary).get("num", 0)), "has": has})


## Whether a row lacks column `column` (inherited counts when the box is checked).
func is_missing(row: Dictionary, column: int) -> bool:
	var found: int = (row["has"] as PackedInt32Array)[column]
	return found == TSpeciesArt.Has.MISSING or (inherited_missing.button_pressed and found == TSpeciesArt.Has.INHERITED)


## How many species and forms lack column `column`.
func missing_count(column: int) -> int:
	var count: int = 0
	for row: Dictionary in rows:
		if is_missing(row, column):
			count += 1
	return count


## Fills the table for the filter, the box and the search, and the summary.
func refresh() -> void:
	if rows.is_empty():
		scan()
	tree.clear()
	shown = PackedStringArray()
	var root: TreeItem = tree.create_item()
	var needle: String = search.text.strip_edges().to_lower()
	var mode: int = filter.selected
	var own: Texture2D = TIcons.texture(&"check", ICON_SIZE)
	var none: Texture2D = TIcons.texture(&"close", ICON_SIZE)
	for row: Dictionary in rows:
		var row_name: String = str(row["name"])
		if not needle.is_empty() and not row_name.to_lower().contains(needle) and not str(row["num"]).begins_with(needle):
			continue
		if mode == SHOW_MISSING_ANY:
			var any: bool = false
			for i: int in COLUMNS.size():
				any = any or is_missing(row, i)
			if not any:
				continue
		elif mode > SHOW_ALL and not is_missing(row, mode - 2):
			continue
		var item: TreeItem = tree.create_item(root)
		item.set_text(0, "#%04d" % int(row["num"]))
		item.set_text(1, row_name)
		for i: int in COLUMNS.size():
			var found: int = (row["has"] as PackedInt32Array)[i]
			var cell: int = i + 2
			item.set_text_alignment(cell, HORIZONTAL_ALIGNMENT_CENTER)
			if found == TSpeciesArt.Has.OWN:
				item.set_icon(cell, own)
				item.set_icon_modulate(cell, Color(0.45, 0.85, 0.55))
			elif found == TSpeciesArt.Has.INHERITED:
				item.set_text(cell, tr("APP_SPRITES_INHERITED"))
				item.set_custom_color(cell, Color(0.95, 0.75, 0.35) if inherited_missing.button_pressed else Color(0.7, 0.7, 0.7))
			else:
				item.set_icon(cell, none)
				item.set_icon_modulate(cell, Color(0.95, 0.4, 0.4))
		shown.append(row_name)
	var counts: PackedStringArray = PackedStringArray()
	for i: int in COLUMNS.size():
		counts.append("%s %d" % [tr(str(COLUMNS[i][2])), missing_count(i)])
	summary.text = tr("APP_SPRITES_SUMMARY").format({"shown": shown.size(), "total": rows.size(), "counts": " · ".join(counts)})


func _on_activated() -> void:
	var item: TreeItem = tree.get_selected()
	if item != null:
		form_chosen.emit(item.get_text(1))
