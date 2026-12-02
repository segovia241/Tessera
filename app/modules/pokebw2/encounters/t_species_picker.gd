class_name TSpeciesPicker
extends PopupPanel
## A searchable list of the project's species and forms with their menu icons, to pick the species
## of an encounter slot (or any list with icons: `names` and `icon_of`, as the item picker). The first
## row empties the choice. Emits `chosen` with the name ("" to empty) on a left click or Enter; the
## mouse wheel only scrolls (ItemList reports wheel steps as clicks too).

signal chosen(species_name: String)

const ICON: int = 32
const ICONS_PER_FRAME: int = 40
const LIST_SIZE: Vector2 = Vector2(300, 380)

var project_dir: String = ""
var names: PackedStringArray = PackedStringArray()
var shown: PackedStringArray = PackedStringArray()
var search: LineEdit = null
var list: ItemList = null
var icon_of: Callable = Callable()
## Whether the first row empties the choice (off for a choice that cannot be empty, a trainer's class).
var allow_empty: bool = true
var _icons: Dictionary[String, Texture2D] = {}
var _next_icon: int = 0


func _init(p_project_dir: String = "", p_names: PackedStringArray = PackedStringArray(), p_icon_of: Callable = Callable()) -> void:
	project_dir = p_project_dir
	icon_of = p_icon_of
	names = p_names
	if names.is_empty():
		for entry: Variant in TSpeciesArt.species_index(project_dir):
			for form: Variant in (entry as Dictionary).get("forms", []):
				names.append(str((form as Dictionary).get("name", "")))
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
	add_child(box)
	search = LineEdit.new()
	search.placeholder_text = "APP_ENCOUNTERS_SEARCH"
	search.clear_button_enabled = true
	search.text_changed.connect(func(_text: String) -> void: refresh())
	search.text_submitted.connect(func(_text: String) -> void:
		var first: int = 1 if allow_empty else 0
		if shown.size() > first:
			_choose(first))
	box.add_child(search)
	list = ItemList.new()
	list.custom_minimum_size = LIST_SIZE
	list.fixed_icon_size = Vector2i(ICON, ICON)
	list.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	list.item_activated.connect(_choose)
	list.item_clicked.connect(func(index: int, _at: Vector2, button: int) -> void:
		if button == MOUSE_BUTTON_LEFT:
			_choose(index))
	box.add_child(list)
	refresh()


## Opens under `anchor` with the search empty.
func open_at(anchor: Control) -> void:
	search.text = ""
	refresh()
	var at: Vector2 = anchor.get_screen_position() + Vector2(0, anchor.size.y)
	popup(Rect2i(Vector2i(at), Vector2i.ZERO))
	search.grab_focus.call_deferred()


## Lists the species whose name holds the search text.
func refresh() -> void:
	var needle: String = search.text.strip_edges().to_lower()
	list.clear()
	shown = PackedStringArray([""]) if allow_empty else PackedStringArray()
	if allow_empty:
		list.add_item(tr("APP_ENCOUNTERS_EMPTY_SLOT"))
	for species_name: String in names:
		if needle.is_empty() or species_name.to_lower().contains(needle):
			shown.append(species_name)
			list.add_item(species_name, _icons.get(species_name))
	_next_icon = 1 if allow_empty else 0


func _process(_delta: float) -> void:
	if not visible or _next_icon < 0 or _next_icon >= shown.size() or (allow_empty and _next_icon == 0):
		return
	var budget: int = ICONS_PER_FRAME
	while budget > 0 and _next_icon < shown.size():
		var species_name: String = shown[_next_icon]
		if not _icons.has(species_name):
			_icons[species_name] = icon_of.call(species_name) if icon_of.is_valid() else TSpeciesArt.menu_icon(project_dir, species_name, ICON)
			budget -= 1
		list.set_item_icon(_next_icon, _icons[species_name])
		_next_icon += 1


func _choose(index: int) -> void:
	if index < 0 or index >= shown.size():
		return
	hide()
	chosen.emit(shown[index])
