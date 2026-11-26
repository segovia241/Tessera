class_name TSpeciesGraphicsScreen
extends TScreen
## The species graphics editor: search a species, pick one of its forms, and see and replace its
## front and back sprites (always animated), menu icon, overworld sprite and cry, normal or shiny,
## male or female. A file is chosen with a button or dropped on its card; GIFs and sprite sheets
## become the sheet and timeline the game reads. Changes wait until Save, which writes them where
## the game looks for them (`TSpeciesArt`).

const SLOT_TITLES: Array[String] = ["APP_SPECIES_ART_FRONT", "APP_SPECIES_ART_BACK", "APP_SPECIES_ART_ICON", "APP_SPECIES_ART_OVERWORLD"]
const SLOT_HINTS: Array[String] = ["APP_SPECIES_ART_HINT_ANIMATED", "APP_SPECIES_ART_HINT_ANIMATED", "APP_SPECIES_ART_HINT_ICON", "APP_SPECIES_ART_HINT_OVERWORLD"]
const IMAGE_FILTERS: PackedStringArray = ["*.png, *.gif, *.webp ; Images"]
const AUDIO_FILTERS: PackedStringArray = ["*.ogg, *.wav, *.mp3 ; Audio"]
const PREVIEW_SIZE: Vector2 = Vector2(200, 200)
const LIST_WIDTH: int = 290
const ONE_COLUMN_BELOW: int = 760

## The widgets of one graphic's card.
class SlotCard:
	extends RefCounted
	var slot: TSpeciesArt.Slot = TSpeciesArt.Slot.FRONT
	var card: TCard = null
	var body: BoxContainer = null
	var preview: TSpeciesPreview = null
	var status: Label = null
	var remove_button: TIconButton = null
	var sheet_box: HFlowContainer = null
	var frame_width: SpinBox = null
	var frame_height: SpinBox = null
	var ticks: SpinBox = null
	var file: String = ""

var project_path: String = ""
var index: Array = []
var shown_indices: PackedInt32Array = PackedInt32Array()
var entry: Dictionary = {}
var form: Dictionary = {}
var shiny: bool = false
var female: bool = false
var pending: Dictionary[String, Dictionary] = {}
var pending_cries: Dictionary[String, String] = {}
var art: TSpeciesArt = null
var app_bar: TAppBar
var search: TTextField
var species_list: ItemList
var title_label: Label
var number_label: Label
var form_picker: OptionButton
var sex_tabs: TSegmented
var shiny_toggle: CheckButton
var cards: Array[SlotCard] = []
var grid: GridContainer
var cry_card: TCard
var cry_status: Label
var cry_play: Button
var cry_remove: TIconButton
var cry_player: AudioStreamPlayer
var message_label: Label
var save_button: Button
var discard_button: Button
var empty_state: TEmptyState
var editor_column: VBoxContainer


func _init(p_app: TesseraApp = null, p_project_path: String = "", species: String = "") -> void:
	super(p_app)
	project_path = p_project_path
	art = TSpeciesArt.new(project_path)
	index = TSpeciesArt.species_index()
	var column: VBoxContainer = TUi.vbox(0)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(column)
	app_bar = TAppBar.new()
	app_bar.show_back = true
	app_bar.title = "APP_SPECIES_ART_TITLE"
	app_bar.subtitle = project_path.get_file()
	app_bar.back_pressed.connect(_on_back)
	if not TProjectService.is_mobile():
		app_bar.add_action(&"folder", "APP_SPECIES_ART_SHOW_FOLDER").pressed.connect(_show_folder)
	column.add_child(app_bar)
	var body: HBoxContainer = TUi.hbox(0)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	body.add_child(_build_list())
	body.add_child(_build_editor())
	column.add_child(_build_footer())
	cry_player = AudioStreamPlayer.new()
	add_child(cry_player)
	_filter("")
	if not species.is_empty():
		select_species(species)
	else:
		_show_empty(true)
	_update_footer()


func _ready() -> void:
	get_window().files_dropped.connect(_on_files_dropped)
	_relayout.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_relayout()


func _exit_tree() -> void:
	if get_window().files_dropped.is_connected(_on_files_dropped):
		get_window().files_dropped.disconnect(_on_files_dropped)


func _build_list() -> Control:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = TTokens.SIDEBAR
	panel.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var margin: MarginContainer = TUi.margin(TTokens.SPACE_M)
	margin.add_child(box)
	panel.add_child(margin)
	search = TTextField.new()
	search.placeholder = "APP_SPECIES_ART_SEARCH"
	search.text_changed.connect(_filter)
	search.text_submitted.connect(func(_text: String) -> void:
		if shown_indices.size() > 0:
			_choose_row(0))
	box.add_child(search)
	species_list = ItemList.new()
	species_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	species_list.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	species_list.item_selected.connect(_choose_row)
	box.add_child(species_list)
	return panel


func _build_editor() -> Control:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var holder: MarginContainer = TUi.margin(TTokens.SPACE_XL)
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(holder)
	var stack: VBoxContainer = TUi.vbox(0)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.add_child(stack)
	empty_state = TEmptyState.new()
	empty_state.icon_name = &"pencil"
	empty_state.title = "APP_SPECIES_ART_EMPTY_TITLE"
	empty_state.message = "APP_SPECIES_ART_EMPTY_MESSAGE"
	empty_state.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(empty_state)
	editor_column = TUi.vbox(TTokens.SPACE_L)
	editor_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_child(editor_column)
	editor_column.add_child(_build_header())
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_L)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_L)
	editor_column.add_child(grid)
	for slot: TSpeciesArt.Slot in [TSpeciesArt.Slot.FRONT, TSpeciesArt.Slot.BACK, TSpeciesArt.Slot.ICON, TSpeciesArt.Slot.OVERWORLD]:
		var slot_card: SlotCard = _build_card(slot)
		cards.append(slot_card)
		grid.add_child(slot_card.card)
	editor_column.add_child(_build_cry())
	var tip: Label = TUi.wrapped_label("APP_SPECIES_ART_TIP", TTokens.CAPTION)
	editor_column.add_child(tip)
	return scroll


func _build_header() -> Control:
	var header: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var names: HBoxContainer = TUi.hbox(TTokens.SPACE_M)
	title_label = TUi.label("", TTokens.DISPLAY)
	title_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	names.add_child(title_label)
	number_label = TUi.label("", TTokens.SECONDARY_TEXT)
	number_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	number_label.size_flags_vertical = Control.SIZE_SHRINK_END
	names.add_child(number_label)
	header.add_child(names)
	var controls: HFlowContainer = HFlowContainer.new()
	controls.add_theme_constant_override("h_separation", TTokens.SPACE_L)
	controls.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	var form_box: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	form_box.add_child(TUi.label("APP_SPECIES_ART_FORM", TTokens.FIELD_LABEL))
	form_picker = OptionButton.new()
	form_picker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	form_picker.custom_minimum_size = Vector2(200, TTokens.TOUCH_MIN)
	form_picker.item_selected.connect(_choose_form)
	form_box.add_child(form_picker)
	controls.add_child(form_box)
	sex_tabs = TSegmented.new()
	sex_tabs.options = PackedStringArray(["APP_SPECIES_ART_MALE", "APP_SPECIES_ART_FEMALE"])
	sex_tabs.expand = false
	sex_tabs.selected_changed.connect(func(i: int) -> void:
		female = i == 1
		_refresh_all())
	controls.add_child(sex_tabs)
	shiny_toggle = CheckButton.new()
	shiny_toggle.text = "APP_SPECIES_ART_SHINY"
	shiny_toggle.toggled.connect(func(on: bool) -> void:
		shiny = on
		_refresh_all())
	controls.add_child(shiny_toggle)
	header.add_child(controls)
	return header


func _build_card(slot: TSpeciesArt.Slot) -> SlotCard:
	var slot_card: SlotCard = SlotCard.new()
	slot_card.slot = slot
	slot_card.card = TCard.new()
	slot_card.card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_card.body = BoxContainer.new()
	slot_card.body.add_theme_constant_override("separation", TTokens.SPACE_M)
	slot_card.card.add_child(slot_card.body)
	slot_card.preview = TSpeciesPreview.new()
	slot_card.preview.native_size = slot == TSpeciesArt.Slot.ICON or slot == TSpeciesArt.Slot.OVERWORLD
	slot_card.preview.custom_minimum_size = PREVIEW_SIZE if not slot_card.preview.native_size else Vector2.ZERO
	slot_card.preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER if slot_card.preview.native_size else Control.SIZE_FILL
	slot_card.body.add_child(slot_card.preview)
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_card.body.add_child(box)
	var top: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var title: Label = TUi.label(SLOT_TITLES[slot], TTokens.CARD_TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	slot_card.remove_button = TIconButton.new()
	slot_card.remove_button.icon_name = &"trash"
	slot_card.remove_button.tooltip_text = "APP_SPECIES_ART_REMOVE"
	slot_card.remove_button.pressed.connect(_remove_slot.bind(slot))
	top.add_child(slot_card.remove_button)
	box.add_child(top)
	slot_card.status = TUi.wrapped_label("", TTokens.SECONDARY_TEXT)
	slot_card.status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(slot_card.status)
	box.add_child(TUi.wrapped_label(SLOT_HINTS[slot], TTokens.CAPTION))
	if slot == TSpeciesArt.Slot.FRONT or slot == TSpeciesArt.Slot.BACK:
		slot_card.sheet_box = HFlowContainer.new()
		slot_card.sheet_box.add_theme_constant_override("h_separation", TTokens.SPACE_S)
		slot_card.sheet_box.add_theme_constant_override("v_separation", TTokens.SPACE_S)
		slot_card.sheet_box.visible = false
		slot_card.frame_width = _spin(1, 1024, "APP_SPECIES_ART_FRAME_WIDTH")
		slot_card.frame_height = _spin(1, 1024, "APP_SPECIES_ART_FRAME_HEIGHT")
		slot_card.ticks = _spin(1, 120, "APP_SPECIES_ART_TICKS")
		slot_card.ticks.value = TSpeciesArt.DEFAULT_TICKS
		for spin: SpinBox in [slot_card.frame_width, slot_card.frame_height, slot_card.ticks]:
			slot_card.sheet_box.add_child(spin)
		var apply: Button = TUi.button("APP_SPECIES_ART_APPLY", TTokens.SECONDARY_BUTTON)
		apply.pressed.connect(_reslice.bind(slot))
		slot_card.sheet_box.add_child(apply)
		box.add_child(slot_card.sheet_box)
	var filler: Control = TUi.spacer(true)
	box.add_child(filler)
	var choose: Button = TUi.button("APP_SPECIES_ART_CHOOSE", TTokens.SECONDARY_BUTTON, &"folder")
	choose.pressed.connect(_pick_image.bind(slot))
	box.add_child(choose)
	return slot_card


func _spin(low: int, high: int, tip: String) -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.tooltip_text = tip
	spin.prefix = tr(tip)
	spin.custom_minimum_size = Vector2(96, 0)
	return spin


func _build_cry() -> Control:
	cry_card = TCard.new()
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_M)
	cry_card.add_child(row)
	cry_play = TUi.button("APP_SPECIES_ART_PLAY", TTokens.PRIMARY_BUTTON, &"play")
	cry_play.pressed.connect(_play_cry)
	row.add_child(cry_play)
	var texts: VBoxContainer = TUi.vbox(2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(TUi.label("APP_SPECIES_ART_CRY", TTokens.CARD_TITLE))
	cry_status = TUi.wrapped_label("", TTokens.SECONDARY_TEXT)
	cry_status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	texts.add_child(cry_status)
	row.add_child(texts)
	var choose: Button = TUi.button("APP_SPECIES_ART_CHOOSE", TTokens.SECONDARY_BUTTON, &"folder")
	choose.pressed.connect(_pick_cry)
	row.add_child(choose)
	cry_remove = TIconButton.new()
	cry_remove.icon_name = &"trash"
	cry_remove.tooltip_text = "APP_SPECIES_ART_REMOVE"
	cry_remove.pressed.connect(_remove_cry)
	row.add_child(cry_remove)
	return cry_card


func _build_footer() -> Control:
	var bar: PanelContainer = PanelContainer.new()
	bar.theme_type_variation = TTokens.TOOLBAR
	var footer: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	bar.add_child(footer)
	message_label = TUi.wrapped_label("", TTokens.SECONDARY_TEXT)
	message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	footer.add_child(message_label)
	discard_button = TUi.button("APP_SPECIES_ART_DISCARD", TTokens.SECONDARY_BUTTON)
	discard_button.pressed.connect(discard)
	footer.add_child(discard_button)
	save_button = TUi.button("APP_SPECIES_ART_SAVE", TTokens.PRIMARY_BUTTON, &"check")
	save_button.pressed.connect(save)
	footer.add_child(save_button)
	return bar


func _relayout() -> void:
	if grid != null:
		var room: float = size.x - LIST_WIDTH
		grid.columns = 1 if room < ONE_COLUMN_BELOW else 2
		for slot_card: SlotCard in cards:
			slot_card.body.vertical = room < ONE_COLUMN_BELOW / 2.0


func _filter(query: String) -> void:
	var text: String = query.strip_edges().to_lower()
	species_list.clear()
	shown_indices.clear()
	for i: int in index.size():
		var item: Dictionary = index[i] as Dictionary
		var name_text: String = str(item.get("name", ""))
		var number: int = int(item.get("num", 0))
		if not text.is_empty() and not name_text.to_lower().contains(text) and not str(number).begins_with(text.trim_prefix("#").lstrip("0")):
			continue
		species_list.add_item("#%04d  %s" % [number, name_text])
		shown_indices.append(i)


func _highlight(item: Dictionary) -> void:
	species_list.deselect_all()
	for row: int in shown_indices.size():
		if index[shown_indices[row]] == item:
			species_list.select(row)
			species_list.ensure_current_is_visible()
			return


func _choose_row(row: int) -> void:
	if row < 0 or row >= shown_indices.size():
		return
	_show_entry(index[shown_indices[row]] as Dictionary)


## Shows a species (base name or a form's name).
func select_species(species_name: String) -> bool:
	for item: Variant in index:
		var forms: Array = (item as Dictionary).get("forms", []) as Array
		for i: int in forms.size():
			if str((forms[i] as Dictionary).get("name", "")) == species_name:
				_show_entry(item as Dictionary, i)
				_highlight(item as Dictionary)
				return true
	return false


func _show_entry(item: Dictionary, form_index: int = 0) -> void:
	entry = item
	title_label.text = str(item.get("name", ""))
	number_label.text = "#%04d" % int(item.get("num", 0))
	form_picker.clear()
	for f: Variant in item.get("forms", []):
		var forme: String = str((f as Dictionary).get("forme", ""))
		form_picker.add_item(tr("APP_SPECIES_ART_FORM_BASE") if forme.is_empty() else forme.replace("-", " "))
	form_picker.disabled = form_picker.item_count <= 1
	form_picker.select(form_index)
	_choose_form(form_index)
	_show_empty(false)


func _choose_form(form_index: int) -> void:
	var forms: Array = entry.get("forms", []) as Array
	if form_index < 0 or form_index >= forms.size():
		return
	form = forms[form_index] as Dictionary
	var base: String = str(entry.get("name", ""))
	art.set_species(str(form.get("name", "")), base if base != str(form.get("name", "")) else "")
	var has_sexes: bool = str(form.get("gender", "")).is_empty()
	sex_tabs.visible = has_sexes
	if not has_sexes:
		female = str(form.get("gender", "")) == "F"
	else:
		female = sex_tabs.selected == 1
	for slot_card: SlotCard in cards:
		if slot_card.sheet_box != null:
			slot_card.sheet_box.visible = false
	_refresh_all()


func _show_empty(on: bool) -> void:
	empty_state.visible = on
	editor_column.visible = not on


func _key(slot: TSpeciesArt.Slot) -> String:
	return "%s|%d|%d|%d" % [art.species, slot, int(shiny), int(female)]


func _refresh_all() -> void:
	for slot_card: SlotCard in cards:
		_refresh_card(slot_card)
	_refresh_cry()
	_update_footer()


func _refresh_card(slot_card: SlotCard) -> void:
	var kind: TSpeciesPreview.Kind = TSpeciesPreview.Kind.ANIMATED
	if slot_card.slot == TSpeciesArt.Slot.ICON:
		kind = TSpeciesPreview.Kind.ICON
	elif slot_card.slot == TSpeciesArt.Slot.OVERWORLD:
		kind = TSpeciesPreview.Kind.OVERWORLD
	var change: Dictionary = pending.get(_key(slot_card.slot), {})
	if not change.is_empty():
		var prepared: TSpeciesArt.Prepared = change.get("prepared") as TSpeciesArt.Prepared
		if prepared != null:
			slot_card.preview.show_art(prepared.image, prepared.meta, kind)
			slot_card.status.text = tr("APP_SPECIES_ART_STATUS_NEW").format({"file": prepared.source.get_file(), "frames": prepared.frame_count})
		else:
			var fallback: Dictionary = _without_variant(slot_card.slot)
			slot_card.preview.show_art(fallback.get("image") as Image, fallback.get("meta", {}) as Dictionary, kind)
			slot_card.status.text = tr("APP_SPECIES_ART_STATUS_REMOVED")
		slot_card.remove_button.disabled = false
		return
	var shown: Dictionary = art.current(slot_card.slot, shiny, female)
	slot_card.preview.show_art(shown.get("image") as Image, shown.get("meta", {}) as Dictionary, kind)
	var source: String = str(shown.get("source", ""))
	var exact: bool = bool(shown.get("exact", false))
	match source:
		"project":
			slot_card.status.text = tr("APP_SPECIES_ART_STATUS_PROJECT").format({"file": str(shown.get("path", ""))})
		"default":
			slot_card.status.text = tr("APP_SPECIES_ART_STATUS_DEFAULT")
		_:
			slot_card.status.text = tr("APP_SPECIES_ART_STATUS_NONE")
	if not source.is_empty() and not exact:
		slot_card.status.text = tr("APP_SPECIES_ART_STATUS_FALLBACK").format({"file": str(shown.get("path", ""))})
	slot_card.remove_button.disabled = source != "project" or not exact


## What the game would show once this variant is removed from the project.
func _without_variant(slot: TSpeciesArt.Slot) -> Dictionary:
	return art.current(slot, shiny, female, true)


func _refresh_cry() -> void:
	var change: Variant = pending_cries.get(art.species)
	if change is String:
		cry_status.text = tr("APP_SPECIES_ART_CRY_REMOVED") if (change as String).is_empty() else tr("APP_SPECIES_ART_CRY_NEW").format({"file": (change as String).get_file()})
		cry_play.disabled = (change as String).is_empty()
		cry_remove.disabled = false
		return
	var existing: String = art.existing_cry()
	cry_status.text = tr("APP_SPECIES_ART_STATUS_PROJECT").format({"file": TSpeciesArt.CRY_DIR.path_join(existing.get_file())}) if not existing.is_empty() else tr("APP_SPECIES_ART_CRY_NONE")
	cry_play.disabled = existing.is_empty()
	cry_remove.disabled = existing.is_empty()


func _cry_file() -> String:
	var change: Variant = pending_cries.get(art.species)
	if change is String:
		return change as String
	return art.existing_cry()


func _play_cry() -> void:
	var stream: AudioStream = TSpeciesArt.load_audio(_cry_file())
	if stream == null:
		return
	cry_player.stream = stream
	cry_player.play()


## Takes `file` for a slot of the shown variant. Returns an error key, or "".
func choose_file(slot: TSpeciesArt.Slot, file: String, frame_size: Vector2i = Vector2i.ZERO, ticks: int = TSpeciesArt.DEFAULT_TICKS) -> String:
	var prepared: TSpeciesArt.Prepared = TSpeciesArt.prepare(slot, file, frame_size, ticks)
	if not prepared.error.is_empty():
		_say(tr(prepared.error), true)
		return prepared.error
	if art.timeline_conflict(slot, shiny, female, prepared):
		_say(tr("APP_SPECIES_ART_ERROR_LAYOUT"), true)
		return "APP_SPECIES_ART_ERROR_LAYOUT"
	pending[_key(slot)] = {"prepared": prepared, "species": art.species, "slot": slot, "shiny": shiny, "female": female}
	var slot_card: SlotCard = cards[slot]
	slot_card.file = file
	if slot_card.sheet_box != null:
		var is_sheet: bool = file.get_extension().to_lower() != "gif"
		slot_card.sheet_box.visible = is_sheet
		var cell: Array = prepared.meta.get("frame_size", [0, 0]) as Array
		slot_card.frame_width.set_value_no_signal(float(cell[0]))
		slot_card.frame_height.set_value_no_signal(float(cell[1]))
		slot_card.ticks.set_value_no_signal(float(ticks))
	_refresh_card(slot_card)
	_say(tr("APP_SPECIES_ART_CHOSEN").format({"file": file.get_file()}), false)
	_update_footer()
	return ""


## Takes `file` as the cry of the shown form. Returns an error key, or "".
func choose_cry(file: String) -> String:
	if not file.get_extension().to_lower() in TSpeciesArt.AUDIO_EXTENSIONS:
		_say(tr("APP_SPECIES_ART_ERROR_FORMAT"), true)
		return "APP_SPECIES_ART_ERROR_FORMAT"
	if TSpeciesArt.load_audio(file) == null:
		_say(tr("APP_SPECIES_ART_ERROR_AUDIO"), true)
		return "APP_SPECIES_ART_ERROR_AUDIO"
	pending_cries[art.species] = file
	_refresh_cry()
	_update_footer()
	_play_cry()
	return ""


func _reslice(slot: TSpeciesArt.Slot) -> void:
	var slot_card: SlotCard = cards[slot]
	if slot_card.file.is_empty():
		return
	choose_file(slot, slot_card.file, Vector2i(int(slot_card.frame_width.value), int(slot_card.frame_height.value)), int(slot_card.ticks.value))


func _remove_slot(slot: TSpeciesArt.Slot) -> void:
	var key: String = _key(slot)
	if pending.has(key) and pending[key].get("prepared") != null:
		pending.erase(key)
	else:
		pending[key] = {"prepared": null, "species": art.species, "slot": slot, "shiny": shiny, "female": female}
	if cards[slot].sheet_box != null:
		cards[slot].sheet_box.visible = false
	_refresh_card(cards[slot])
	_update_footer()


func _remove_cry() -> void:
	if pending_cries.has(art.species) and not pending_cries[art.species].is_empty():
		pending_cries.erase(art.species)
	else:
		pending_cries[art.species] = ""
	_refresh_cry()
	_update_footer()


## Writes every waiting change into the project. Returns how many failed.
func save() -> int:
	var failed: int = 0
	var writer: TSpeciesArt = TSpeciesArt.new(project_path)
	for key: String in pending:
		var change: Dictionary = pending[key]
		writer.set_species(str(change["species"]))
		var slot: TSpeciesArt.Slot = change["slot"] as TSpeciesArt.Slot
		var prepared: TSpeciesArt.Prepared = change.get("prepared") as TSpeciesArt.Prepared
		if prepared == null:
			writer.remove(slot, bool(change["shiny"]), bool(change["female"]))
		elif not writer.save(slot, bool(change["shiny"]), bool(change["female"]), prepared).is_empty():
			failed += 1
	for species_name: String in pending_cries:
		writer.set_species(species_name)
		if pending_cries[species_name].is_empty():
			writer.remove_cry()
		elif not writer.save_cry(pending_cries[species_name]).is_empty():
			failed += 1
	pending.clear()
	pending_cries.clear()
	for slot_card: SlotCard in cards:
		if slot_card.sheet_box != null:
			slot_card.sheet_box.visible = false
	_refresh_all()
	if failed > 0:
		_say(tr("APP_SPECIES_ART_ERROR_WRITE"), true)
	else:
		TToast.show_message(self, tr("APP_SPECIES_ART_SAVED"), TToast.KIND_SUCCESS)
		_say(tr("APP_SPECIES_ART_SAVED"), false)
	return failed


func discard() -> void:
	pending.clear()
	pending_cries.clear()
	for slot_card: SlotCard in cards:
		if slot_card.sheet_box != null:
			slot_card.sheet_box.visible = false
	_refresh_all()
	_say("", false)


func has_changes() -> bool:
	return not pending.is_empty() or not pending_cries.is_empty()


func _update_footer() -> void:
	var count: int = pending.size() + pending_cries.size()
	save_button.disabled = count == 0
	discard_button.disabled = count == 0
	if count > 0 and message_label.text.is_empty():
		message_label.text = tr("APP_SPECIES_ART_PENDING").format({"count": count})


func _say(text: String, is_error: bool) -> void:
	message_label.text = text
	message_label.theme_type_variation = TTokens.ERROR_TEXT if is_error else TTokens.SECONDARY_TEXT
	if text.is_empty():
		_update_footer()


func _pick_image(slot: TSpeciesArt.Slot) -> void:
	_open_picker(IMAGE_FILTERS, func(file: String) -> void: choose_file(slot, file))


func _pick_cry() -> void:
	_open_picker(AUDIO_FILTERS, func(file: String) -> void: choose_cry(file))


func _open_picker(filters: PackedStringArray, done: Callable) -> void:
	var picker: FileDialog = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = true
	picker.filters = filters
	picker.title = tr("APP_SPECIES_ART_CHOOSE")
	picker.file_selected.connect(done)
	picker.visibility_changed.connect(func() -> void:
		if not picker.visible:
			picker.queue_free())
	add_child(picker)
	picker.popup_centered_ratio(0.6)


func _on_files_dropped(files: PackedStringArray) -> void:
	if not is_visible_in_tree() or files.is_empty() or form.is_empty():
		return
	var point: Vector2 = get_global_mouse_position()
	var file: String = files[0]
	if cry_card.get_global_rect().has_point(point) or file.get_extension().to_lower() in TSpeciesArt.AUDIO_EXTENSIONS:
		choose_cry(file)
		return
	for slot_card: SlotCard in cards:
		if slot_card.card.get_global_rect().has_point(point):
			choose_file(slot_card.slot, file)
			return
	_say(tr("APP_SPECIES_ART_DROP_ON_CARD"), true)


func _show_folder() -> void:
	OS.shell_show_in_file_manager(project_path.path_join(TSpeciesArt.ANIMATED_DIR).path_join(art.id) if not art.id.is_empty() else project_path)


func handle_back() -> bool:
	if has_changes():
		var d: TConfirmDialog = TConfirmDialog.ask(self, tr("APP_SPECIES_ART_DISCARD_TITLE"), tr("APP_SPECIES_ART_DISCARD_MESSAGE"), tr("APP_SPECIES_ART_DISCARD"), true)
		d.confirmed.connect(func() -> void:
			discard()
			if app != null:
				app.pop_screen())
		return true
	return false


func _on_back() -> void:
	if not handle_back() and app != null:
		app.pop_screen()
