class_name TSettingsScreen
extends TScreen
## App settings: language, theme (system, light, dark) and interface size. Theme and size are saved
## in user://settings.cfg, the language by [TLocale]; all apply to the whole app at once.

var theme_picker: TSegmented
var scale_picker: TSegmented
var language_picker: OptionButton
var language_codes: PackedStringArray = PackedStringArray()
var about_item: TListItem


func _init(p_app: TesseraApp = null) -> void:
	super(p_app)
	var column: VBoxContainer = TUi.vbox(0)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(column)
	var bar: TAppBar = TAppBar.new()
	bar.title = "APP_SETTINGS_TITLE"
	bar.show_back = true
	bar.back_pressed.connect(func() -> void: app.pop_screen())
	column.add_child(bar)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var page: TContentColumn = TContentColumn.new()
	page.max_width = 720
	scroll.add_child(page)
	var body: VBoxContainer = TUi.vbox(TTokens.SPACE_XL)
	page.add_child(body)

	var general: VBoxContainer = _section(body, "APP_SETTINGS_GENERAL")
	language_picker = OptionButton.new()
	language_picker.custom_minimum_size = Vector2(260, TTokens.TOUCH_MIN)
	language_codes.append(TLocale.SYSTEM)
	language_picker.add_item(TLocale.SYSTEM_KEY)
	for code: String in TLocale.available():
		language_codes.append(code)
		language_picker.add_item(TLocale.language_name(code))
		language_picker.set_item_auto_translate_mode(language_picker.item_count - 1, Node.AUTO_TRANSLATE_MODE_DISABLED)
	language_picker.select(maxi(0, language_codes.find(TLocale.current())))
	language_picker.item_selected.connect(func(i: int) -> void: app.set_locale(language_codes[i]))
	_row(general, "APP_SETTINGS_LANGUAGE", "APP_SETTINGS_LANGUAGE_HINT", language_picker)

	var appearance: VBoxContainer = _section(body, "APP_SETTINGS_APPEARANCE")
	theme_picker = TSegmented.new()
	theme_picker.options = PackedStringArray(["APP_SETTINGS_THEME_SYSTEM", "APP_SETTINGS_THEME_LIGHT", "APP_SETTINGS_THEME_DARK"])
	theme_picker.selected = TAppSettings.MODES.find(app.settings.theme_mode)
	theme_picker.custom_minimum_size.x = 260
	theme_picker.selected_changed.connect(func(i: int) -> void: app.set_theme_mode(TAppSettings.MODES[i]))
	_row(appearance, "APP_SETTINGS_THEME", "APP_SETTINGS_THEME_HINT", theme_picker)
	appearance.add_child(HSeparator.new())
	scale_picker = TSegmented.new()
	scale_picker.options = PackedStringArray(TAppSettings.SCALE_NAMES)
	scale_picker.selected = app.settings.scale_index()
	scale_picker.custom_minimum_size.x = 300
	scale_picker.selected_changed.connect(func(i: int) -> void: app.set_ui_scale(TAppSettings.SCALES[i]))
	_row(appearance, "APP_SETTINGS_SCALE", "APP_SETTINGS_SCALE_HINT", scale_picker)

	var projects: VBoxContainer = _section(body, "APP_SETTINGS_PROJECTS", true)
	var folder: TListItem = TListItem.new()
	folder.icon_name = &"folder"
	folder.title = "APP_SETTINGS_PROJECTS_FOLDER"
	folder.subtitle = TUi.pretty_path(app.projects_dir)
	projects.add_child(folder)

	var about: VBoxContainer = _section(body, "APP_SETTINGS_ABOUT", true)
	about_item = TListItem.new()
	about_item.icon_name = &"tiles"
	about_item.title = "Tessera"
	about.add_child(about_item)
	retranslate()
	for m: TAppModule in app.modules.modules:
		var item: TListItem = TListItem.new()
		item.icon_name = &"layers"
		item.title = m.display_name
		item.subtitle = m.description if not m.description.is_empty() else "APP_SETTINGS_MODULE_INCLUDED"
		about.add_child(item)


func _section(parent: Control, heading: String, flush: bool = false) -> VBoxContainer:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	parent.add_child(box)
	var title: Label = TUi.label(heading, TTokens.FIELD_LABEL)
	title.uppercase = true
	box.add_child(title)
	var card: TCard = TCard.new()
	if flush:
		card.set_variations(TTokens.CARD_FLUSH, TTokens.CARD_FLUSH, TTokens.CARD_FLUSH)
	box.add_child(card)
	var inner: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
	card.add_child(inner)
	return inner


func _row(parent: Control, heading: String, caption: String, control: Control) -> TResponsiveContainer:
	var row: TResponsiveContainer = TResponsiveContainer.new()
	row.stack_below = 560
	row.separation = TTokens.SPACE_M
	var texts: VBoxContainer = TUi.vbox(2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_child(TUi.label(heading, TTokens.BODY_STRONG))
	texts.add_child(TUi.wrapped_label(caption, TTokens.CAPTION))
	row.add_child(texts)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	parent.add_child(row)
	return row


func retranslate() -> void:
	about_item.subtitle = tr("APP_SETTINGS_ABOUT_SUBTITLE").format({"version": Engine.get_version_info().get("string", "")})
