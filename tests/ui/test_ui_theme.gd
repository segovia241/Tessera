extends TTest


func run() -> void:
	for dark: bool in [false, true]:
		var label: String = "dark" if dark else "light"
		var built: Theme = TThemeBuilder.build_dark() if dark else TThemeBuilder.build_light()
		check(built != null, "%s theme builds" % label)
		_check_variations(built, label)
		var saved: Theme = TUi.load_theme(dark)
		check(saved != null, "%s saved theme loads" % label)
		_check_variations(saved, label + " saved")
		check(saved.get_color(&"accent", TTokens.COLORS_TYPE) == built.get_color(&"accent", TTokens.COLORS_TYPE),
			"%s saved theme matches the palette (regenerate with tools/ui/build_theme.gd)" % label)
		await _check_touch_targets(built, label)
	_check_contrast(TPalette.light(), "light")
	_check_contrast(TPalette.dark(), "dark")
	_check_icons()
	check_eq(TTokens.breakpoint_for_width(360), TTokens.Breakpoint.PHONE, "360 px is phone")
	check_eq(TTokens.breakpoint_for_width(800), TTokens.Breakpoint.TABLET, "800 px is tablet")
	check_eq(TTokens.breakpoint_for_width(1280), TTokens.Breakpoint.DESKTOP, "1280 px is desktop")


func _check_variations(t: Theme, label: String) -> void:
	for v: StringName in TTokens.VARIATIONS:
		check_eq(t.get_type_variation_base(v), TTokens.VARIATIONS[v], "%s: variation %s" % [label, v])
	check(t.has_color(&"accent", TTokens.COLORS_TYPE), "%s: TColors.accent exists" % label)
	check(t.default_font != null, "%s: default font set" % label)


func _check_touch_targets(t: Theme, label: String) -> void:
	var host: Control = Control.new()
	host.theme = t
	host.size = Vector2(800, 600)
	root.add_child(host)
	var controls: Array[Control] = []
	for v: StringName in TTokens.BUTTON_VARIATIONS:
		if v == TTokens.SEGMENT_BUTTON or v == TTokens.ICON_BUTTON:
			continue
		var b: Button = Button.new()
		b.text = "Button"
		b.theme_type_variation = v
		host.add_child(b)
		controls.append(b)
	var line: LineEdit = LineEdit.new()
	host.add_child(line)
	controls.append(line)
	var icon_button: TIconButton = TIconButton.new(&"plus", "Add")
	host.add_child(icon_button)
	controls.append(icon_button)
	var segmented: TSegmented = TSegmented.new()
	segmented.options = PackedStringArray(["One", "Two"])
	host.add_child(segmented)
	controls.append(segmented)
	var check_box: CheckBox = CheckBox.new()
	check_box.text = "Check"
	host.add_child(check_box)
	controls.append(check_box)
	await process_frame
	for c: Control in controls:
		var m: Vector2 = c.get_combined_minimum_size()
		check(m.y >= TTokens.TOUCH_MIN, "%s: %s %s height %.0f >= %d" % [label, c.get_class(), c.theme_type_variation, m.y, TTokens.TOUCH_MIN])
	check(icon_button.get_combined_minimum_size().x >= TTokens.TOUCH_MIN, "%s: icon button width" % label)
	host.queue_free()


func _luminance(c: Color) -> float:
	var ch: Callable = func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * ch.call(c.r) + 0.7152 * ch.call(c.g) + 0.0722 * ch.call(c.b)


func _contrast(a: Color, b: Color) -> float:
	var la: float = _luminance(a)
	var lb: float = _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _check_contrast(p: TPalette, label: String) -> void:
	check(_contrast(p.text, p.surface) >= 7.0, "%s: body text contrast" % label)
	check(_contrast(p.text_2, p.surface) >= 4.5, "%s: secondary text contrast" % label)
	check(_contrast(p.text_3, p.surface) >= 3.0, "%s: caption contrast" % label)
	check(_contrast(p.on_accent, p.accent) >= 4.0, "%s: primary button contrast" % label)
	check(_contrast(p.accent_text, p.accent_soft) >= 4.5, "%s: secondary button contrast" % label)
	check(_contrast(p.toast_text, p.toast_bg) >= 7.0, "%s: toast contrast" % label)


func _check_icons() -> void:
	for icon_name: StringName in TIcons.PATHS:
		var tex: Texture2D = TIcons.texture(icon_name)
		check(tex != null and tex.get_width() == TTokens.ICON_SIZE, "icon %s renders" % icon_name)
