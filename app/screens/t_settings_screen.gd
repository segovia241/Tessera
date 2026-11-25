class_name TSettingsScreen
extends TScreen
## App settings: theme (system, light, dark) and interface size, saved in user://settings.cfg and
## applied to the whole app at once.

var theme_picker: TSegmented
var scale_picker: TSegmented


func _init(p_app: TesseraApp = null) -> void:
	super(p_app)
	var column := TUi.vbox(0)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(column)
	var bar := TAppBar.new()
	bar.title = "Settings"
	bar.show_back = true
	bar.back_pressed.connect(func() -> void: app.pop_screen())
	column.add_child(bar)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var page := TContentColumn.new()
	page.max_width = 720
	scroll.add_child(page)
	var body := TUi.vbox(TTokens.SPACE_XL)
	page.add_child(body)

	var appearance := _section(body, "Appearance")
	theme_picker = TSegmented.new()
	theme_picker.options = PackedStringArray(["System", "Light", "Dark"])
	theme_picker.selected = TAppSettings.MODES.find(app.settings.theme_mode)
	theme_picker.custom_minimum_size.x = 260
	theme_picker.selected_changed.connect(func(i: int) -> void: app.set_theme_mode(TAppSettings.MODES[i]))
	_row(appearance, "Theme", "Follow your device or pick light or dark.", theme_picker)
	appearance.add_child(HSeparator.new())
	scale_picker = TSegmented.new()
	scale_picker.options = PackedStringArray(TAppSettings.SCALE_NAMES)
	scale_picker.selected = app.settings.scale_index()
	scale_picker.custom_minimum_size.x = 300
	scale_picker.selected_changed.connect(func(i: int) -> void: app.set_ui_scale(TAppSettings.SCALES[i]))
	_row(appearance, "Interface size", "Makes text and buttons bigger or smaller.", scale_picker)

	var projects := _section(body, "Projects", true)
	var folder := TListItem.new()
	folder.icon_name = &"folder"
	folder.title = "New projects folder"
	folder.subtitle = TUi.pretty_path(app.projects_dir)
	projects.add_child(folder)

	var about := _section(body, "About", true)
	var info := TListItem.new()
	info.icon_name = &"tiles"
	info.title = "Tessera"
	info.subtitle = "Grid RPG maker · Godot %s" % Engine.get_version_info().get("string", "")
	about.add_child(info)
	for m: TAppModule in app.modules.modules:
		var item := TListItem.new()
		item.icon_name = &"layers"
		item.title = m.display_name
		item.subtitle = m.description if not m.description.is_empty() else "Module included in this build"
		about.add_child(item)


func _section(parent: Control, heading: String, flush: bool = false) -> VBoxContainer:
	var box := TUi.vbox(TTokens.SPACE_S)
	parent.add_child(box)
	var title := TUi.label(heading.to_upper(), TTokens.FIELD_LABEL)
	box.add_child(title)
	var card := TCard.new()
	if flush:
		card.set_variations(TTokens.CARD_FLUSH, TTokens.CARD_FLUSH, TTokens.CARD_FLUSH)
	box.add_child(card)
	var inner := TUi.vbox(TTokens.SPACE_XS)
	card.add_child(inner)
	return inner


func _row(parent: Control, heading: String, caption: String, control: Control) -> TResponsiveContainer:
	var row := TResponsiveContainer.new()
	row.stack_below = 560
	row.separation = TTokens.SPACE_M
	var texts := TUi.vbox(2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_child(TUi.label(heading, TTokens.BODY_STRONG))
	texts.add_child(TUi.wrapped_label(caption, TTokens.CAPTION))
	row.add_child(texts)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	parent.add_child(row)
	return row
