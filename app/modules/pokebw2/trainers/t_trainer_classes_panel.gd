class_name TTrainerClassesPanel
extends HBoxContainer
## The Trainers module's Classes tab: every trainer class (`TTrainerClassFiles`: Tessera's, with the
## project's changes, and the project's own) on the left with its sprite, searched by name or id
## (New class); on the right the chosen one: its sprite (Import a PNG, or one of the sprites there
## are), name, sex, base money and its three musics (spotting the player, battle, victory), with
## Restore original for Tessera's classes and Delete for the project's own. Every change is written
## at once.

## A class changed (written).
signal changed(class_id: String)

const LIST_WIDTH: int = 300
const ICON: int = 32
const SEXES: Array[Array] = [["", "APP_CLASSES_SEX_ANY"], ["male", "APP_CLASSES_SEX_MALE"], ["female", "APP_CLASSES_SEX_FEMALE"]]

var project_dir: String = ""
## The class shown ("" for none).
var class_id: String = ""
var list: ItemList = null
var search: LineEdit = null
var _listed: PackedStringArray = PackedStringArray()
var _sheet: VBoxContainer = null
var _icons: Dictionary[String, Texture2D] = {}


func _init(p_project_dir: String = "") -> void:
	project_dir = p_project_dir
	add_theme_constant_override("separation", TTokens.SPACE_M)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_list_card())
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	_sheet = TUi.vbox(TTokens.SPACE_M)
	_sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_sheet)
	refresh_list()
	show_class(_listed[0] if not _listed.is_empty() else "")


## Lists the classes whose name or id holds the search text.
func refresh_list() -> void:
	list.clear()
	_listed = PackedStringArray()
	var needle: String = search.text.strip_edges().to_lower() if search != null else ""
	for id: String in TTrainerClassFiles.ids(project_dir):
		var shown: String = label_of(project_dir, id)
		if not needle.is_empty() and not shown.to_lower().contains(needle):
			continue
		list.add_item(shown, _icon(id))
		_listed.append(id)
		if id == class_id:
			list.select(list.item_count - 1)


## Shows a class ("" for none).
func show_class(id: String) -> void:
	class_id = id
	for i: int in _listed.size():
		if _listed[i] == id:
			list.select(i)
	_build_sheet()


## A class's name with its id ("Ace Trainer (ace_trainer_f)"), as lists show it.
static func label_of(p_project_dir: String, id: String) -> String:
	return "%s (%s)" % [str(TTrainerClassFiles.data(p_project_dir, id).get("name", id)), id]


## The id in a label made by `label_of`.
static func id_of_label(label: String) -> String:
	var open: int = label.rfind("(")
	return label.substr(open + 1).trim_suffix(")") if open >= 0 and label.ends_with(")") else label


## Sets a field of the shown class and writes it.
func set_field(key: String, value: Variant) -> void:
	if class_id.is_empty():
		return
	TTrainerClassFiles.set_field(project_dir, class_id, key, value)
	_icons.erase(class_id)
	changed.emit(class_id)


## Makes a class of the project's own and shows it; returns its id.
func new_class(class_title: String = "") -> String:
	var id: String = TTrainerClassFiles.create(project_dir, class_title if not class_title.is_empty() else tr("APP_CLASSES_NEW_NAME"))
	if id.is_empty():
		return ""
	if search != null:
		search.text = ""
	refresh_list()
	show_class(id)
	changed.emit(id)
	return id


## Gives the shown class a front sprite from a picture (`TTrainerClassFiles.import_sprite`).
func import_sprite(file: String) -> Error:
	var result: Error = TTrainerClassFiles.import_sprite(project_dir, class_id, file)
	_icons.erase(class_id)
	refresh_list()
	_build_sheet()
	changed.emit(class_id)
	return result


func _list_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(_mark(&"trainer"))
	var title: Label = TUi.label("APP_CLASSES_TAB", TTokens.CARD_TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var add: Button = TUi.button("APP_CLASSES_NEW", TTokens.SECONDARY_BUTTON, &"plus")
	add.pressed.connect(func() -> void: new_class())
	head.add_child(add)
	box.add_child(head)
	search = LineEdit.new()
	search.placeholder_text = "APP_CLASSES_SEARCH"
	search.right_icon = TIcons.texture(&"search", 16)
	search.clear_button_enabled = true
	search.text_changed.connect(func(_t: String) -> void: refresh_list())
	box.add_child(search)
	list = ItemList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.fixed_icon_size = Vector2i(ICON, ICON)
	list.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	list.item_selected.connect(func(i: int) -> void: show_class(_listed[i]))
	box.add_child(list)
	var card: PanelContainer = _card(box)
	card.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	return card


func _build_sheet() -> void:
	for child: Node in _sheet.get_children():
		_sheet.remove_child(child)
		child.queue_free()
	if class_id.is_empty():
		var empty: TEmptyState = TEmptyState.new()
		empty.icon_name = &"trainer"
		empty.title = "APP_CLASSES_EMPTY_TITLE"
		empty.message = "APP_CLASSES_EMPTY_MESSAGE"
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_sheet.add_child(empty)
		return
	var data: Dictionary = TTrainerClassFiles.data(project_dir, class_id)
	var own: bool = TTrainerClassFiles.is_new(project_dir, class_id)
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_L)
	var picture: TextureRect = TextureRect.new()
	picture.texture = TTrainerClassFiles.sprite_texture(project_dir, str(data.get("front", "")))
	picture.custom_minimum_size = Vector2(96, 96)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(picture)
	var text: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title: Label = TUi.label(label_of(project_dir, class_id), TTokens.TITLE)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.add_child(title)
	var status: String = "APP_CREATURES_OWN" if own else ("APP_CREATURES_CHANGED" if TTrainerClassFiles.is_changed(project_dir, class_id) else "APP_CREATURES_ORIGINAL")
	text.add_child(TUi.label(status, TTokens.CAPTION))
	row.add_child(text)
	if own:
		var delete: Button = TUi.button("APP_CLASSES_DELETE", TTokens.SECONDARY_BUTTON, &"trash")
		delete.pressed.connect(func() -> void:
			TTrainerClassFiles.delete(project_dir, class_id)
			changed.emit(class_id)
			refresh_list()
			show_class(_listed[0] if not _listed.is_empty() else ""))
		row.add_child(delete)
	else:
		var restore: Button = TUi.button("APP_CREATURES_RESTORE", TTokens.SECONDARY_BUTTON, &"reset")
		restore.disabled = not TTrainerClassFiles.is_changed(project_dir, class_id)
		restore.pressed.connect(func() -> void:
			TTrainerClassFiles.restore(project_dir, class_id)
			_icons.erase(class_id)
			changed.emit(class_id)
			refresh_list()
			_build_sheet())
		row.add_child(restore)
	_sheet.add_child(_card(row, TTokens.SPACE_M))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	var name_field: LineEdit = LineEdit.new()
	name_field.text = str(data.get("name", ""))
	name_field.custom_minimum_size = Vector2(260, 0)
	name_field.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_field.text_submitted.connect(func(value: String) -> void:
		set_field("name", value.strip_edges())
		refresh_list())
	name_field.focus_exited.connect(func() -> void:
		if is_instance_valid(name_field) and name_field.text.strip_edges() != str(TTrainerClassFiles.data(project_dir, class_id).get("name", "")):
			set_field("name", name_field.text.strip_edges())
			refresh_list())
	_field(grid, "APP_CLASSES_NAME", name_field)
	var sex: OptionButton = OptionButton.new()
	for pair: Array in SEXES:
		sex.add_item(tr(str(pair[1])))
	var sex_index: int = 0
	for i: int in SEXES.size():
		if str(SEXES[i][0]) == str(data.get("sex", "")):
			sex_index = i
	sex.select(sex_index)
	sex.item_selected.connect(func(i: int) -> void: set_field("sex", str(SEXES[i][0])))
	_field(grid, "APP_CLASSES_SEX", sex)
	var money: SpinBox = SpinBox.new()
	money.max_value = 255
	money.value = int(data.get("money", 0))
	money.tooltip_text = "APP_CLASSES_MONEY_TIP"
	money.value_changed.connect(func(v: float) -> void: set_field("money", int(v)))
	_field(grid, "APP_CLASSES_MONEY", money)
	for pair: Array in [["eye_music", "APP_CLASSES_EYE_MUSIC"], ["battle_music", "APP_CLASSES_BATTLE_MUSIC"], ["win_music", "APP_CLASSES_WIN_MUSIC"]]:
		_field(grid, str(pair[1]), _music_picker(str(pair[0]), str(data.get(str(pair[0]), ""))))
	var sprite_row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var sprites: OptionButton = OptionButton.new()
	sprites.fit_to_longest_item = false
	sprites.custom_minimum_size = Vector2(200, 0)
	sprites.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sprites.add_item(tr("APP_CLASSES_NO_SPRITE"))
	var names: PackedStringArray = TTrainerClassFiles.sprite_names(project_dir)
	for sprite_name: String in names:
		sprites.add_item(sprite_name)
	sprites.select(names.find(str(data.get("front", ""))) + 1)
	sprites.item_selected.connect(func(i: int) -> void:
		set_field("front", names[i - 1] if i > 0 else "")
		refresh_list()
		_build_sheet())
	sprite_row.add_child(sprites)
	var import_button: Button = TUi.button("APP_CLASSES_IMPORT_SPRITE", TTokens.SECONDARY_BUTTON, &"image")
	import_button.tooltip_text = "APP_CLASSES_IMPORT_SPRITE_TIP"
	import_button.pressed.connect(_pick_sprite)
	sprite_row.add_child(import_button)
	_field(grid, "APP_CLASSES_SPRITE", sprite_row)
	_sheet.add_child(_card(grid, TTokens.SPACE_M))


## A picker of the tracks the Music tab offers for the field's kind (`TBattleMusicFiles`); a track
## the class has that is not offered is shown, marked and not choosable again.
func _music_picker(key: String, chosen: String) -> OptionButton:
	var picker: OptionButton = OptionButton.new()
	picker.name = "Music_" + key
	picker.fit_to_longest_item = false
	picker.custom_minimum_size = Vector2(200, 0)
	picker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	picker.add_item(tr("APP_CLASSES_NO_MUSIC"))
	var tracks: PackedStringArray = TBattleMusicFiles.configured(project_dir, TBattleMusicFiles.kind_of_key(key))
	for track: String in tracks:
		picker.add_item(TBattleMusicFiles.label(track))
	if not chosen.is_empty() and not tracks.has(chosen):
		tracks.append(chosen)
		picker.add_item(tr("APP_CLASSES_MUSIC_NOT_OFFERED").format({"track": TBattleMusicFiles.label(chosen)}))
		picker.set_item_disabled(picker.item_count - 1, true)
	picker.select(tracks.find(chosen) + 1)
	picker.item_selected.connect(func(i: int) -> void: set_field(key, tracks[i - 1] if i > 0 else ""))
	return picker


func _pick_sprite() -> void:
	var picker: FileDialog = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = true
	picker.filters = PackedStringArray(["*.png, *.webp ; Images"])
	picker.title = tr("APP_CLASSES_IMPORT_SPRITE")
	picker.file_selected.connect(func(file: String) -> void: import_sprite(file))
	picker.visibility_changed.connect(func() -> void:
		if not picker.visible:
			picker.queue_free())
	add_child(picker)
	picker.popup_centered_ratio(0.6)


func _icon(id: String) -> Texture2D:
	if not _icons.has(id):
		var texture: Texture2D = TTrainerClassFiles.sprite_texture(project_dir, str(TTrainerClassFiles.data(project_dir, id).get("front", "")))
		_icons[id] = texture
	return _icons[id]


func _field(grid: GridContainer, key: String, control: Control) -> void:
	grid.add_child(TUi.label(key, TTokens.FIELD_LABEL))
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(control)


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
