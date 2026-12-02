class_name TSpeciesGraphicsScreen
extends TScreen
## The species graphics editor: search a species, pick one of its forms, and see and replace its
## front and back sprites (always animated), menu icon, overworld sprite and cry, normal or shiny,
## male or female. A file is chosen with a button or dropped on its card; GIFs and sprite sheets
## become the sheet and timeline the game reads. Changes wait until Save, which writes them where
## the game looks for them (`TSpeciesArt`).
## Embedded (`embedded`), it is the Graphics page of the Creatures module's species sheet
## (`TCreaturesPanel`): no app bar, list, title or Pokédex and On the map pages of its own (the sheet
## has them as pages), the sheet tells it
## the species (`select_species`), bulk import and the folder are in its footer, and what is still
## pending is saved when the sheet closes.

const SLOT_TITLES: Array[String] = ["APP_SPECIES_ART_FRONT", "APP_SPECIES_ART_BACK", "APP_SPECIES_ART_ICON", "APP_SPECIES_ART_OVERWORLD", "APP_SPECIES_ART_FOOTPRINT", "APP_SPECIES_ART_OVERWORLD_SURF", "APP_SPECIES_ART_OVERWORLD_FLY"]
const SLOT_HINTS: Array[String] = ["APP_SPECIES_ART_HINT_ANIMATED", "APP_SPECIES_ART_HINT_ANIMATED", "APP_SPECIES_ART_HINT_ICON", "APP_SPECIES_ART_HINT_OVERWORLD", "APP_SPECIES_ART_HINT_FOOTPRINT", "APP_SPECIES_ART_HINT_OVERWORLD_STATE", "APP_SPECIES_ART_HINT_OVERWORLD_STATE"]
const PAGES: PackedStringArray = ["APP_SPECIES_ART_PAGE_GRAPHICS", "APP_SPECIES_ART_PAGE_DEX", "APP_SPECIES_ART_PAGE_MAP"]
const LOCOMOTION_KEYS: PackedStringArray = ["APP_SPECIES_ART_MOVE_WALK", "APP_SPECIES_ART_MOVE_FLY", "APP_SPECIES_ART_MOVE_SURF", "APP_SPECIES_ART_MOVE_FLOAT"]
const BEHAVIOR_KEYS: PackedStringArray = ["APP_SPECIES_ART_BEHAVIOR_IGNORE", "APP_SPECIES_ART_BEHAVIOR_FLEE", "APP_SPECIES_ART_BEHAVIOR_APPROACH", "APP_SPECIES_ART_BEHAVIOR_AGGRESSIVE"]
const LANGUAGE_NAMES: PackedStringArray = ["English", "Español"]
const SIDE_WIDTH: int = 240
const MAX_HEIGHT: int = 96
## The list's icons: the first icon frame at B2W2's size (Tessera's icons are drawn at 2x).
const LIST_ICON: int = 32
## Icons loaded per frame while the list fills, so opening and searching stay instant.
const ICONS_PER_FRAME: int = 40
const IMAGE_FILTERS: PackedStringArray = ["*.png, *.gif, *.webp ; Images"]
const AUDIO_FILTERS: PackedStringArray = ["*.ogg, *.wav, *.mp3 ; Audio"]
const PREVIEW_SIZE: Vector2 = Vector2(0, 186)
const LIST_WIDTH: int = 290
const ONE_COLUMN_BELOW: int = 620

## The widgets of one graphic's card.
class SlotCard:
	extends RefCounted
	var slot: TSpeciesArt.Slot = TSpeciesArt.Slot.FRONT
	var card: TCard = null
	var preview: TSpeciesPreview = null
	var status: Label = null
	var remove_button: TIconButton = null
	var sheet_box: HFlowContainer = null
	var frame_width: SpinBox = null
	var frame_height: SpinBox = null
	var ticks: SpinBox = null
	var height: SpinBox = null
	var file: String = ""

var project_path: String = ""
## Whether it is the Creatures sheet's Graphics page instead of a screen of its own.
var embedded: bool = false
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
var columns: BoxContainer
var page_tabs: TSegmented
var dex_page: VBoxContainer
var dex_tag: Label
var dex_language: TSegmented
var dex_category: LineEdit
var dex_text: TextEdit
var dex_height: SpinBox
var dex_weight: SpinBox
var dex_color: OptionButton
var dex_shape: OptionButton
var pending_dex: Dictionary[String, Dictionary] = {}
## Profiles on the map waiting to be saved, by species.
var pending_profiles: Dictionary[String, Dictionary] = {}
## Heights off the ground waiting to be saved, by "<species>|<slot>".
var pending_heights: Dictionary[String, int] = {}
var _filling_heights: bool = false
var map_page: VBoxContainer = null
var map_locomotion: OptionButton = null
var map_behavior: OptionButton = null
var map_sleeps: OptionButton = null
var map_tag: Label = null
var language: String = "en"
var progress_bar: ProgressBar = null
var _icons: Dictionary[String, Texture2D] = {}
var _icon_rows_left: int = 0
var progress_label: Label = null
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


func _init(p_app: TesseraApp = null, p_project_path: String = "", species: String = "", p_embedded: bool = false) -> void:
	super(p_app)
	project_path = p_project_path
	embedded = p_embedded
	art = TSpeciesArt.new(project_path)
	index = TSpeciesArt.species_index(project_path)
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
	if not embedded:
		column.add_child(app_bar)
	var body: HBoxContainer = TUi.hbox(0)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	var list_panel: Control = _build_list()
	list_panel.visible = not embedded
	body.add_child(list_panel)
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
	if embedded and has_changes():
		save(true)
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
	species_list.fixed_icon_size = Vector2i(LIST_ICON, LIST_ICON)
	species_list.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.add_child(species_list)
	var bulk: Button = TUi.button("APP_SPECIES_ART_BULK", TTokens.SECONDARY_BUTTON, &"layers")
	bulk.pressed.connect(open_bulk)
	box.add_child(bulk)
	return panel


## The bulk import window: 1. make the folder to fill, 2. import a filled folder.
func open_bulk() -> TDialog:
	var dialog: TDialog = TDialog.new()
	dialog.title = "APP_SPECIES_ART_BULK"
	var make: Button = TUi.button("APP_SPECIES_ART_BULK_MAKE", TTokens.SECONDARY_BUTTON, &"folder")
	make.pressed.connect(func() -> void:
		_open_dir_picker(func(dir: String) -> void:
			dialog.close()
			make_bulk_folder(dir)))
	dialog.content.add_child(make)
	dialog.content.add_child(TUi.wrapped_label("APP_SPECIES_ART_BULK_MAKE_HINT", TTokens.CAPTION))
	var import: Button = TUi.button("APP_SPECIES_ART_BULK_IMPORT", TTokens.PRIMARY_BUTTON, &"export")
	import.pressed.connect(func() -> void:
		_open_dir_picker(func(dir: String) -> void:
			dialog.close()
			ask_bulk_import(dir)))
	dialog.content.add_child(import)
	dialog.content.add_child(TUi.wrapped_label("APP_SPECIES_ART_BULK_IMPORT_HINT", TTokens.CAPTION))
	dialog.open(self)
	return dialog


## Step 1: writes the folder to fill inside `parent` and shows it.
func make_bulk_folder(parent: String) -> String:
	var root: String = TSpeciesBulk.make_template(parent, project_path)
	if root.is_empty():
		_say(tr("APP_SPECIES_ART_ERROR_WRITE"), true)
		return ""
	_say(tr("APP_SPECIES_ART_BULK_MADE").format({"folder": root}), false)
	if not TProjectService.is_mobile() and is_inside_tree() and not OS.has_feature("headless") and DisplayServer.get_name() != "headless":
		OS.shell_show_in_file_manager(root.path_join(TSpeciesBulk.README))
	return root


## Step 2: says how many files a filled folder has, and imports them when confirmed.
func ask_bulk_import(root: String) -> void:
	var items: Array[TSpeciesBulk.Item] = TSpeciesBulk.scan(root, project_path)
	var usable: int = 0
	for item: TSpeciesBulk.Item in items:
		if item.error.is_empty():
			usable += 1
	if usable == 0:
		_say(tr("APP_SPECIES_ART_BULK_EMPTY"), true)
		return
	var d: TConfirmDialog = TConfirmDialog.ask(self, tr("APP_SPECIES_ART_BULK_IMPORT"), tr("APP_SPECIES_ART_BULK_CONFIRM").format({"count": usable}), tr("APP_SPECIES_ART_BULK_IMPORT"))
	d.confirmed.connect(func() -> void: bulk_import_in_background(items))


## Imports scanned files on the worker threads, showing the progress, then the result.
func bulk_import_in_background(items: Array[TSpeciesBulk.Item]) -> TSpeciesBulk.Report:
	var job: TSpeciesBulk.Job = TSpeciesBulk.Job.new(project_path, items)
	var dialog: TDialog = TDialog.new()
	dialog.title = "APP_SPECIES_ART_BULK"
	dialog.dismissable = false
	progress_bar = ProgressBar.new()
	progress_bar.max_value = maxi(1, job.total)
	progress_bar.custom_minimum_size = Vector2(360, 0)
	dialog.content.add_child(progress_bar)
	progress_label = TUi.label("", TTokens.SECONDARY_TEXT)
	progress_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	dialog.content.add_child(progress_label)
	dialog.open(self)
	job.start()
	while not job.done():
		_show_progress(job.progress(), job.total)
		await get_tree().process_frame
	_show_progress(job.total, job.total)
	dialog.close()
	progress_bar = null
	progress_label = null
	_show_report(job.report)
	return job.report


func _show_progress(finished: int, total: int) -> void:
	if progress_bar == null:
		return
	progress_bar.value = finished
	progress_label.text = tr("APP_SPECIES_ART_BULK_PROGRESS").format({"done": finished, "total": total})


## Imports scanned files into the project at once and shows what was skipped.
func bulk_import(items: Array[TSpeciesBulk.Item]) -> TSpeciesBulk.Report:
	var report: TSpeciesBulk.Report = TSpeciesBulk.apply(project_path, items)
	_show_report(report)
	return report


func _show_report(report: TSpeciesBulk.Report) -> void:
	_icons.clear()
	_icon_rows_left = shown_indices.size()
	_refresh_all()
	_say(tr("APP_SPECIES_ART_BULK_DONE").format({"count": report.imported, "species": report.species, "skipped": report.skipped.size()}), false)
	if not report.skipped.is_empty():
		var dialog: TDialog = TDialog.new()
		dialog.title = tr("APP_SPECIES_ART_BULK_SKIPPED").format({"count": report.skipped.size()})
		for skipped: Dictionary in report.skipped.slice(0, 40):
			var file: String = str(skipped["file"])
			var row: Label = TUi.wrapped_label("%s/%s · %s" % [file.get_base_dir().get_file(), file.get_file(), tr(str(skipped["reason"]))], TTokens.CAPTION)
			row.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			dialog.content.add_child(row)
		dialog.add_action("UI_CONFIRM", TTokens.PRIMARY_BUTTON, true)
		dialog.open(self)


func _open_dir_picker(done: Callable) -> void:
	var picker: FileDialog = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = true
	picker.title = tr("APP_SPECIES_ART_BULK")
	picker.dir_selected.connect(done)
	picker.visibility_changed.connect(func() -> void:
		if not picker.visible:
			picker.queue_free())
	add_child(picker)
	picker.popup_centered_ratio(0.6)


func _build_editor() -> Control:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var holder: MarginContainer = TUi.margin(0 if embedded else TTokens.SPACE_XL)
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
	columns = BoxContainer.new()
	columns.add_theme_constant_override("separation", TTokens.SPACE_L)
	editor_column.add_child(columns)
	var sprites: VBoxContainer = TUi.vbox(TTokens.SPACE_L)
	sprites.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sprites.size_flags_stretch_ratio = 2.0
	columns.add_child(sprites)
	var small: VBoxContainer = TUi.vbox(TTokens.SPACE_L)
	small.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	small.custom_minimum_size = Vector2(SIDE_WIDTH, 0)
	columns.add_child(small)
	for slot: TSpeciesArt.Slot in [TSpeciesArt.Slot.FRONT, TSpeciesArt.Slot.BACK, TSpeciesArt.Slot.ICON, TSpeciesArt.Slot.OVERWORLD,
			TSpeciesArt.Slot.OVERWORLD_SURF, TSpeciesArt.Slot.OVERWORLD_FLY, TSpeciesArt.Slot.FOOTPRINT]:
		var slot_card: SlotCard = _build_card(slot)
		cards.append(slot_card)
		(sprites if slot == TSpeciesArt.Slot.FRONT or slot == TSpeciesArt.Slot.BACK else small).add_child(slot_card.card)
	small.add_child(_build_cry())
	editor_column.add_child(_build_dex())
	editor_column.add_child(_build_map_page())
	return scroll


func _build_header() -> Control:
	var header: HFlowContainer = HFlowContainer.new()
	header.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	header.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	title_label = TUi.label("", TTokens.TITLE)
	title_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	header.add_child(title_label)
	number_label = TUi.label("", TTokens.SECONDARY_TEXT)
	number_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	number_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(number_label)
	form_picker = OptionButton.new()
	form_picker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	form_picker.custom_minimum_size = Vector2(170, TTokens.TOUCH_MIN)
	form_picker.item_selected.connect(_choose_form)
	header.add_child(form_picker)
	sex_tabs = TSegmented.new()
	sex_tabs.options = PackedStringArray(["APP_SPECIES_ART_MALE", "APP_SPECIES_ART_FEMALE"])
	sex_tabs.expand = false
	sex_tabs.selected_changed.connect(func(i: int) -> void:
		female = i == 1
		_refresh_all())
	header.add_child(sex_tabs)
	shiny_toggle = CheckButton.new()
	shiny_toggle.text = "APP_SPECIES_ART_SHINY"
	shiny_toggle.toggled.connect(func(on: bool) -> void:
		shiny = on
		_refresh_all())
	header.add_child(shiny_toggle)
	page_tabs = TSegmented.new()
	page_tabs.options = PAGES
	page_tabs.expand = false
	page_tabs.selected_changed.connect(show_page)
	header.add_child(page_tabs)
	title_label.visible = not embedded
	number_label.visible = not embedded
	page_tabs.visible = not embedded
	return header


## Graphics (0) or Pokédex (1).
func show_page(page: int) -> void:
	if page_tabs.selected != page:
		page_tabs.set_block_signals(true)
		page_tabs.selected = page
		page_tabs.set_block_signals(false)
	columns.visible = page == 0
	dex_page.visible = page == 1
	if map_page != null:
		map_page.visible = page == 2
	for button: Button in sex_tabs.buttons:
		button.disabled = page != 0
	shiny_toggle.disabled = page != 0


## The "On the map" page: how the species moves (walks, flies, surfs, floats), how it reacts to the
## player and whether it sleeps at night, out on the map (`TBw2WildProfile`). Each starts at Auto,
## which names what the species' data gives.
func _build_map_page() -> Control:
	map_page = TUi.vbox(TTokens.SPACE_M)
	map_page.visible = false
	var card: TCard = TCard.new()
	map_page.add_child(card)
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_M)
	card.add_child(box)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(TUi.label("APP_SPECIES_ART_PAGE_MAP", TTokens.CARD_TITLE))
	map_tag = TUi.label("", TTokens.CAPTION)
	head.add_child(map_tag)
	box.add_child(head)
	box.add_child(TUi.wrapped_label("APP_SPECIES_ART_MAP_INFO", TTokens.SECONDARY_TEXT))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_L)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	box.add_child(grid)
	map_locomotion = _profile_picker(grid, "APP_SPECIES_ART_MAP_LOCOMOTION", "locomotion")
	map_behavior = _profile_picker(grid, "APP_SPECIES_ART_MAP_BEHAVIOR", "behavior")
	map_sleeps = _profile_picker(grid, "APP_SPECIES_ART_MAP_SLEEPS", "sleeps")
	return map_page


func _profile_picker(grid: GridContainer, label: String, key: String) -> OptionButton:
	grid.add_child(TUi.label(label, TTokens.FIELD_LABEL))
	var picker: OptionButton = OptionButton.new()
	picker.custom_minimum_size = Vector2(220, 0)
	picker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	picker.item_selected.connect(func(i: int) -> void: _profile_changed(key, i))
	grid.add_child(picker)
	return picker


func _shown_profile() -> Dictionary:
	if pending_profiles.has(art.species):
		return pending_profiles[art.species]
	return art.profile()


## Fills the map page: Auto (what the data gives), then each choice.
func _refresh_map_page() -> void:
	if map_page == null or art == null or art.species.is_empty():
		return
	var value: Dictionary = _shown_profile()
	var auto: String = tr("APP_SPECIES_ART_MAP_AUTO")
	var walking: TBw2WildProfile.Locomotion = TBw2WildProfile.default_locomotion(art.species, false)
	_fill_picker(map_locomotion, "%s (%s)" % [auto, tr(LOCOMOTION_KEYS[walking])], LOCOMOTION_KEYS, TBw2WildProfile.NAMES.find(str(value.get("locomotion", ""))))
	var behavior: TBw2WildProfile.Behavior = TBw2WildProfile.default_behavior(art.species)
	_fill_picker(map_behavior, "%s (%s)" % [auto, tr(BEHAVIOR_KEYS[behavior])], BEHAVIOR_KEYS, TBw2WildProfile.BEHAVIOR_NAMES.find(str(value.get("behavior", ""))))
	var sleeps_key: String = "APP_SPECIES_ART_MAP_SLEEPS_YES" if TBw2WildProfile.default_sleeps(art.species) else "APP_SPECIES_ART_MAP_SLEEPS_NO"
	var sleeps_set: int = -1
	if value.has("sleeps"):
		sleeps_set = 0 if bool(value["sleeps"]) else 1
	_fill_picker(map_sleeps, "%s (%s)" % [auto, tr(sleeps_key)], PackedStringArray(["APP_SPECIES_ART_MAP_SLEEPS_YES", "APP_SPECIES_ART_MAP_SLEEPS_NO"]), sleeps_set)
	if pending_profiles.has(art.species):
		_set_tag(map_tag, "APP_SPECIES_ART_TAG_NEW", "")
	else:
		_set_tag(map_tag, "APP_SPECIES_ART_TAG_PROJECT" if not value.is_empty() else "APP_SPECIES_ART_TAG_DEFAULT", TSpeciesArt.PROFILE_FILE)


func _fill_picker(picker: OptionButton, auto: String, keys: PackedStringArray, chosen: int) -> void:
	picker.set_block_signals(true)
	picker.clear()
	picker.add_item(auto)
	for key: String in keys:
		picker.add_item(tr(key))
	picker.select(chosen + 1)
	picker.set_block_signals(false)


## A choice on the map page: index 0 is Auto (the key is left out).
func _profile_changed(key: String, p_index: int) -> void:
	var value: Dictionary = _shown_profile().duplicate()
	if p_index == 0:
		value.erase(key)
	else:
		match key:
			"locomotion":
				value[key] = TBw2WildProfile.NAMES[p_index - 1]
			"behavior":
				value[key] = TBw2WildProfile.BEHAVIOR_NAMES[p_index - 1]
			"sleeps":
				value[key] = p_index == 1
	pending_profiles[art.species] = value
	_refresh_map_page()
	_update_footer()


func _build_dex() -> Control:
	dex_page = TUi.vbox(TTokens.SPACE_M)
	dex_page.visible = false
	var card: TCard = TCard.new()
	dex_page.add_child(card)
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_M)
	card.add_child(box)
	dex_tag = _tag()
	dex_language = TSegmented.new()
	dex_language.options = LANGUAGE_NAMES
	dex_language.expand = false
	language = "es" if TranslationServer.get_locale().begins_with("es") else "en"
	dex_language.selected = TSpeciesArt.DEX_LANGUAGES.find(language)
	dex_language.selected_changed.connect(func(i: int) -> void:
		language = TSpeciesArt.DEX_LANGUAGES[i]
		_refresh_dex())
	box.add_child(_card_top("APP_SPECIES_ART_PAGE_DEX", dex_tag, [dex_language] as Array[Control]))
	var numbers: HFlowContainer = HFlowContainer.new()
	numbers.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	numbers.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	dex_category = LineEdit.new()
	dex_category.placeholder_text = "APP_SPECIES_ART_DEX_CATEGORY"
	dex_category.custom_minimum_size = Vector2(240, TTokens.TOUCH_MIN)
	dex_category.text_changed.connect(func(_t: String) -> void: _dex_changed())
	numbers.add_child(dex_category)
	dex_height = _dex_spin("APP_SPECIES_ART_DEX_HEIGHT", " m", 0.1, 100.0)
	numbers.add_child(dex_height)
	dex_weight = _dex_spin("APP_SPECIES_ART_DEX_WEIGHT", " kg", 0.1, 1000.0)
	numbers.add_child(dex_weight)
	dex_color = _dex_picker(TSpeciesArt.COLORS, "APP_SPECIES_ART_DEX_COLOR")
	numbers.add_child(dex_color)
	dex_shape = _dex_picker(TSpeciesArt.SHAPES, "APP_SPECIES_ART_DEX_SHAPE")
	numbers.add_child(dex_shape)
	box.add_child(numbers)
	dex_text = TextEdit.new()
	dex_text.placeholder_text = "APP_SPECIES_ART_DEX_TEXT"
	dex_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	dex_text.custom_minimum_size = Vector2(0, 110)
	dex_text.text_changed.connect(_dex_changed)
	box.add_child(dex_text)
	return dex_page


func _dex_spin(tip: String, suffix: String, step: float, top: float) -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.min_value = 0.0
	spin.max_value = top
	spin.step = step
	spin.suffix = suffix
	spin.tooltip_text = tip
	spin.custom_minimum_size = Vector2(130, 0)
	spin.value_changed.connect(func(_v: float) -> void: _dex_changed())
	return spin


func _dex_picker(values: PackedStringArray, tip: String) -> OptionButton:
	var picker: OptionButton = OptionButton.new()
	picker.tooltip_text = tip
	picker.custom_minimum_size = Vector2(150, TTokens.TOUCH_MIN)
	for value: String in values:
		picker.add_item("APP_SPECIES_ART_%s_%s" % ["COLOR" if values == TSpeciesArt.COLORS else "SHAPE", value.to_upper()])
	picker.item_selected.connect(func(_i: int) -> void: _dex_changed())
	return picker


func _shown_dex() -> Dictionary:
	if pending_dex.has(art.species):
		return pending_dex[art.species]
	return art.dex_entry()


func _refresh_dex() -> void:
	if dex_page == null:
		return
	var value: Dictionary = _shown_dex()
	for control: Control in [dex_category, dex_text, dex_height, dex_weight, dex_color, dex_shape]:
		control.set_block_signals(true)
	dex_category.text = str((value.get("category", {}) as Dictionary).get(language, "")) if value.get("category") is Dictionary else ""
	dex_text.text = str((value.get("text", {}) as Dictionary).get(language, "")) if value.get("text") is Dictionary else ""
	dex_height.value = float(value.get("height", 0.0))
	dex_weight.value = float(value.get("weight", 0.0))
	dex_color.select(maxi(0, TSpeciesArt.COLORS.find(str(value.get("color", "")))))
	dex_shape.select(maxi(0, TSpeciesArt.SHAPES.find(str(value.get("shape", "")))))
	for control: Control in [dex_category, dex_text, dex_height, dex_weight, dex_color, dex_shape]:
		control.set_block_signals(false)
	var tags: Dictionary = {"project": "APP_SPECIES_ART_TAG_PROJECT", "default": "APP_SPECIES_ART_TAG_DEFAULT", "inherited": "APP_SPECIES_ART_TAG_FALLBACK"}
	if pending_dex.has(art.species):
		_set_tag(dex_tag, "APP_SPECIES_ART_TAG_NEW", "")
	else:
		_set_tag(dex_tag, str(tags.get(str(value.get("source", "")), "APP_SPECIES_ART_TAG_NONE")), TSpeciesArt.DEX_FILE)


func _dex_changed() -> void:
	var value: Dictionary = _shown_dex().duplicate(true)
	value.erase("source")
	var category: Dictionary = value.get("category", {}) as Dictionary if value.get("category") is Dictionary else {}
	var text: Dictionary = value.get("text", {}) as Dictionary if value.get("text") is Dictionary else {}
	category[language] = dex_category.text
	text[language] = dex_text.text
	value["category"] = category
	value["text"] = text
	value["height"] = snappedf(dex_height.value, 0.1)
	value["weight"] = snappedf(dex_weight.value, 0.1)
	value["color"] = TSpeciesArt.COLORS[dex_color.selected]
	value["shape"] = TSpeciesArt.SHAPES[dex_shape.selected]
	pending_dex[art.species] = value
	_set_tag(dex_tag, "APP_SPECIES_ART_TAG_NEW", "")
	_update_footer()


## A card's top row: its title, a one-word tag of where the graphic comes from, then icon buttons.
func _card_top(title_key: String, tag: Label, buttons: Array[Control]) -> HBoxContainer:
	var top: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var title: Label = TUi.label(title_key, TTokens.BODY_STRONG)
	top.add_child(title)
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(tag)
	for button: Control in buttons:
		top.add_child(button)
	return top


func _icon_button(icon: StringName, tip: String, action: Callable) -> TIconButton:
	var button: TIconButton = TIconButton.new()
	button.icon_name = icon
	button.tooltip_text = tip
	button.pressed.connect(action)
	return button


func _tag() -> Label:
	var tag: Label = TUi.label("", TTokens.CAPTION)
	tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tag.mouse_filter = Control.MOUSE_FILTER_PASS
	return tag


func _build_card(slot: TSpeciesArt.Slot) -> SlotCard:
	var slot_card: SlotCard = SlotCard.new()
	slot_card.slot = slot
	slot_card.card = TCard.new()
	slot_card.card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	slot_card.card.add_child(box)
	slot_card.status = _tag()
	slot_card.remove_button = _icon_button(&"trash", "APP_SPECIES_ART_REMOVE", _remove_slot.bind(slot))
	var choose: TIconButton = _icon_button(&"folder", SLOT_HINTS[slot], _pick_image.bind(slot))
	box.add_child(_card_top(SLOT_TITLES[slot], slot_card.status, [choose, slot_card.remove_button] as Array[Control]))
	slot_card.preview = TSpeciesPreview.new()
	slot_card.preview.native_size = slot >= TSpeciesArt.Slot.ICON
	slot_card.preview.native_scale = 2 if slot == TSpeciesArt.Slot.FOOTPRINT else 1
	slot_card.preview.light_backdrop = slot == TSpeciesArt.Slot.FOOTPRINT
	if slot_card.preview.native_size:
		slot_card.preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	else:
		slot_card.preview.custom_minimum_size = PREVIEW_SIZE
		slot_card.preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(slot_card.preview)
	if slot == TSpeciesArt.Slot.FRONT or slot == TSpeciesArt.Slot.BACK:
		slot_card.preview.show_ground = true
		slot_card.height = _spin(-MAX_HEIGHT, MAX_HEIGHT, "APP_SPECIES_ART_HEIGHT")
		slot_card.height.custom_minimum_size = Vector2(150, 0)
		slot_card.height.value_changed.connect(_on_height_changed.bind(slot))
		box.add_child(slot_card.height)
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
		slot_card.sheet_box.add_child(_icon_button(&"reset", "APP_SPECIES_ART_APPLY", _reslice.bind(slot)))
		box.add_child(slot_card.sheet_box)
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
	cry_status = _tag()
	cry_play = _icon_button(&"play", "APP_SPECIES_ART_PLAY", _play_cry)
	cry_remove = _icon_button(&"trash", "APP_SPECIES_ART_REMOVE", _remove_cry)
	var choose: TIconButton = _icon_button(&"folder", "APP_SPECIES_ART_HINT_CRY", _pick_cry)
	cry_card.add_child(_card_top("APP_SPECIES_ART_CRY", cry_status, [cry_play, choose, cry_remove] as Array[Control]))
	return cry_card


func _build_footer() -> Control:
	var bar: PanelContainer = PanelContainer.new()
	bar.theme_type_variation = TTokens.TOOLBAR
	var footer: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	bar.add_child(footer)
	message_label = TUi.label("", TTokens.SECONDARY_TEXT)
	message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	message_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if embedded:
		var bulk: Button = TUi.button("APP_SPECIES_ART_BULK", TTokens.SECONDARY_BUTTON, &"layers")
		bulk.pressed.connect(open_bulk)
		footer.add_child(bulk)
		if not TProjectService.is_mobile():
			var folder: Button = TUi.button("APP_SPECIES_ART_SHOW_FOLDER", TTokens.SECONDARY_BUTTON, &"folder")
			folder.pressed.connect(_show_folder)
			footer.add_child(folder)
	footer.add_child(message_label)
	discard_button = TUi.button("APP_SPECIES_ART_DISCARD", TTokens.SECONDARY_BUTTON)
	discard_button.pressed.connect(discard)
	footer.add_child(discard_button)
	save_button = TUi.button("APP_SPECIES_ART_SAVE", TTokens.PRIMARY_BUTTON, &"check")
	save_button.pressed.connect(save)
	footer.add_child(save_button)
	return bar


func _relayout() -> void:
	if columns != null:
		columns.vertical = size.x - (0 if embedded else LIST_WIDTH) < ONE_COLUMN_BELOW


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
		species_list.add_item("#%04d  %s" % [number, name_text], _icons.get(name_text))
		shown_indices.append(i)
	_icon_rows_left = 0 if embedded else shown_indices.size()


func _process(_delta: float) -> void:
	if _icon_rows_left > 0:
		_load_list_icons()


## Fills in the icons of the listed species a few per frame, from the end of what is still missing.
func _load_list_icons() -> void:
	var budget: int = ICONS_PER_FRAME
	while _icon_rows_left > 0 and budget > 0:
		var row: int = shown_indices.size() - _icon_rows_left
		_icon_rows_left -= 1
		if row < 0 or row >= species_list.item_count:
			continue
		var species_name: String = str((index[shown_indices[row]] as Dictionary).get("name", ""))
		if not _icons.has(species_name):
			_icons[species_name] = list_icon(species_name)
			budget -= 1
		species_list.set_item_icon(row, _icons[species_name])


## The first frame of a species' menu icon as the game would show it (project, then Tessera), or
## null when it has none.
func list_icon(species_name: String) -> Texture2D:
	return TSpeciesArt.menu_icon(project_path, species_name, LIST_ICON)


## Forgets the list icons of `species_names` (after they change) and fills them in again.
func refresh_list_icons(species_names: Array) -> void:
	for species_name: Variant in species_names:
		_icons.erase(str(species_name))
	_icon_rows_left = 0 if embedded else shown_indices.size()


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


## Shows a species (base name or a form's name). Embedded, a species the list lacks (one the project
## made after it was read) reads the list again.
func select_species(species_name: String) -> bool:
	if _select_in_index(species_name):
		return true
	if not embedded:
		return false
	index = TSpeciesArt.species_index(project_path)
	_filter("")
	return _select_in_index(species_name)


func _select_in_index(species_name: String) -> bool:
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
	_refresh_dex()
	_refresh_map_page()
	_update_footer()


func _height_key(slot: TSpeciesArt.Slot) -> String:
	return "%s|%d" % [art.species, slot]


func _on_height_changed(value: float, slot: TSpeciesArt.Slot) -> void:
	if _filling_heights or art == null:
		return
	if int(value) == art.height_of(slot):
		pending_heights.erase(_height_key(slot))
	else:
		pending_heights[_height_key(slot)] = int(value)
	_show_height(cards[slot])
	_say("", false)
	_update_footer()


## Puts the side's height (the waiting one, else the saved one) in its box and in the preview.
func _show_height(slot_card: SlotCard) -> void:
	if slot_card.height == null or art == null:
		return
	var height: int = int(pending_heights.get(_height_key(slot_card.slot), art.height_of(slot_card.slot)))
	_filling_heights = true
	slot_card.height.value = height
	_filling_heights = false
	slot_card.height.editable = slot_card.preview.sheet != null
	if slot_card.preview.sheet != null:
		slot_card.preview.sheet.lift = height
		slot_card.preview.queue_redraw()


func _refresh_card(slot_card: SlotCard) -> void:
	_fill_card(slot_card)
	_show_height(slot_card)


func _fill_card(slot_card: SlotCard) -> void:
	var kind: TSpeciesPreview.Kind = TSpeciesPreview.Kind.ANIMATED
	if slot_card.slot == TSpeciesArt.Slot.ICON:
		kind = TSpeciesPreview.Kind.ICON
	elif TSpeciesArt.OVERWORLD_SLOTS.has(slot_card.slot):
		kind = TSpeciesPreview.Kind.OVERWORLD
	elif slot_card.slot == TSpeciesArt.Slot.FOOTPRINT:
		kind = TSpeciesPreview.Kind.STILL
	var change: Dictionary = pending.get(_key(slot_card.slot), {})
	if not change.is_empty():
		var prepared: TSpeciesArt.Prepared = change.get("prepared") as TSpeciesArt.Prepared
		if prepared != null:
			slot_card.preview.show_art(prepared.image, prepared.meta, kind)
			_set_tag(slot_card.status, "APP_SPECIES_ART_TAG_NEW", "%s · %d" % [prepared.source.get_file(), prepared.frame_count])
		else:
			var fallback: Dictionary = _without_variant(slot_card.slot)
			slot_card.preview.show_art(fallback.get("image") as Image, fallback.get("meta", {}) as Dictionary, kind)
			_set_tag(slot_card.status, "APP_SPECIES_ART_TAG_REMOVED", "")
		slot_card.remove_button.disabled = false
		return
	var shown: Dictionary = art.current(slot_card.slot, shiny, female)
	slot_card.preview.show_art(shown.get("image") as Image, shown.get("meta", {}) as Dictionary, kind)
	var source: String = str(shown.get("source", ""))
	var exact: bool = bool(shown.get("exact", false))
	var path: String = str(shown.get("path", ""))
	if source.is_empty():
		_set_tag(slot_card.status, "APP_SPECIES_ART_TAG_NONE", "")
	elif not exact:
		_set_tag(slot_card.status, "APP_SPECIES_ART_TAG_FALLBACK", tr("APP_SPECIES_ART_STATUS_FALLBACK").format({"file": path}))
	elif source == "project":
		_set_tag(slot_card.status, "APP_SPECIES_ART_TAG_PROJECT", path)
	else:
		_set_tag(slot_card.status, "APP_SPECIES_ART_TAG_DEFAULT", path)
	slot_card.remove_button.disabled = source != "project" or not exact


func _set_tag(tag: Label, key: String, detail: String) -> void:
	tag.text = tr(key)
	tag.tooltip_text = detail


## What the game would show once this variant is removed from the project.
func _without_variant(slot: TSpeciesArt.Slot) -> Dictionary:
	return art.current(slot, shiny, female, true)


func _refresh_cry() -> void:
	var change: Variant = pending_cries.get(art.species)
	if change is String:
		var file: String = change as String
		if file.is_empty():
			_set_tag(cry_status, "APP_SPECIES_ART_TAG_REMOVED", "")
		else:
			_set_tag(cry_status, "APP_SPECIES_ART_TAG_NEW", file.get_file())
		cry_play.disabled = file.is_empty()
		cry_remove.disabled = false
		return
	var existing: String = art.existing_cry()
	var shipped: String = art.default_cry()
	if not existing.is_empty():
		_set_tag(cry_status, "APP_SPECIES_ART_TAG_PROJECT", TSpeciesArt.CRY_DIR.path_join(existing.get_file()))
	elif not shipped.is_empty():
		_set_tag(cry_status, "APP_SPECIES_ART_TAG_DEFAULT", shipped)
	else:
		_set_tag(cry_status, "APP_SPECIES_ART_TAG_NONE", "")
	cry_play.disabled = existing.is_empty() and shipped.is_empty()
	cry_remove.disabled = existing.is_empty()


func _cry_file() -> String:
	var change: Variant = pending_cries.get(art.species)
	if change is String:
		return change as String
	var existing: String = art.existing_cry()
	return existing if not existing.is_empty() else ProjectSettings.globalize_path(art.default_cry())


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
## Writes every pending change; `quiet` says nothing (when the Creatures sheet closes).
func save(quiet: bool = false) -> int:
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
	for key: String in pending_heights:
		writer.set_species(key.get_slice("|", 0))
		if not writer.save_height(int(key.get_slice("|", 1)) as TSpeciesArt.Slot, pending_heights[key]).is_empty():
			failed += 1
	for species_name: String in pending_dex:
		writer.set_species(species_name)
		if not writer.save_dex_entry(pending_dex[species_name]).is_empty():
			failed += 1
	for species_name: String in pending_profiles:
		writer.set_species(species_name)
		if not writer.save_profile(pending_profiles[species_name]).is_empty():
			failed += 1
	if not pending_profiles.is_empty():
		TBw2WildProfile.load_file()
	for species_name: String in pending_cries:
		writer.set_species(species_name)
		if pending_cries[species_name].is_empty():
			writer.remove_cry()
		elif not writer.save_cry(pending_cries[species_name]).is_empty():
			failed += 1
	var changed: Array = []
	for key: String in pending:
		changed.append(str(pending[key]["species"]))
	pending.clear()
	pending_heights.clear()
	pending_cries.clear()
	pending_dex.clear()
	pending_profiles.clear()
	refresh_list_icons(changed)
	for slot_card: SlotCard in cards:
		if slot_card.sheet_box != null:
			slot_card.sheet_box.visible = false
	_refresh_all()
	if quiet:
		return failed
	if failed > 0:
		_say(tr("APP_SPECIES_ART_ERROR_WRITE"), true)
	else:
		TToast.show_message(self, tr("APP_SPECIES_ART_SAVED"), TToast.KIND_SUCCESS)
		_say(tr("APP_SPECIES_ART_SAVED"), false)
	return failed


func discard() -> void:
	pending.clear()
	pending_heights.clear()
	pending_cries.clear()
	pending_dex.clear()
	pending_profiles.clear()
	for slot_card: SlotCard in cards:
		if slot_card.sheet_box != null:
			slot_card.sheet_box.visible = false
	_refresh_all()
	_say("", false)


func has_changes() -> bool:
	return not pending.is_empty() or not pending_cries.is_empty() or not pending_dex.is_empty() or not pending_profiles.is_empty()


func _update_footer() -> void:
	var count: int = pending.size() + pending_heights.size() + pending_cries.size() + pending_dex.size() + pending_profiles.size()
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
	picker.title = tr("APP_SPECIES_ART_TITLE")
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
