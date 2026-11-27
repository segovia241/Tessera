class_name TUi
extends RefCounted
## Helpers shared by Tessera UI components and screens: themed control factories, the overlay host
## lookup used by dialogs and toasts, theme loading and density-aware window scaling.

const OVERLAY_GROUP: StringName = &"t_overlay_host"


static func load_theme(dark: bool) -> Theme:
	var path: String = TTokens.THEME_DARK_PATH if dark else TTokens.THEME_LIGHT_PATH
	if ResourceLoader.exists(path):
		var t: Theme = load(path) as Theme
		if t != null:
			return t
	return TThemeBuilder.build_dark() if dark else TThemeBuilder.build_light()


## The dense theme for tool screens (`TThemeBuilder.build_dense`). Set on a screen, it only changes the
## controls it styles; everything else keeps the app theme.
static func load_dense_theme(dark: bool) -> Theme:
	var path: String = TTokens.DENSE_THEME_DARK_PATH if dark else TTokens.DENSE_THEME_LIGHT_PATH
	if ResourceLoader.exists(path):
		var t: Theme = load(path) as Theme
		if t != null:
			return t
	return TThemeBuilder.new(TPalette.dark() if dark else TPalette.light()).build_dense()


static func label(text: String, variation: StringName = &"") -> Label:
	var l: Label = Label.new()
	l.text = text
	l.theme_type_variation = variation
	return l


static func wrapped_label(text: String, variation: StringName = &"") -> Label:
	var l: Label = label(text, variation)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 1
	return l


static func button(text: String, variation: StringName = &"", icon_name: StringName = &"") -> Button:
	var b: Button = Button.new()
	b.text = text
	b.theme_type_variation = variation
	if icon_name != &"":
		b.icon = TIcons.texture(icon_name)
	b.custom_minimum_size.y = TTokens.TOUCH_MIN
	return b


static func spacer(vertical: bool = false) -> Control:
	var c: Control = Control.new()
	if vertical:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func hbox(separation: int = TTokens.SPACE_S) -> HBoxContainer:
	var b: HBoxContainer = HBoxContainer.new()
	b.add_theme_constant_override(&"separation", separation)
	return b


static func vbox(separation: int = TTokens.SPACE_S) -> VBoxContainer:
	var b: VBoxContainer = VBoxContainer.new()
	b.add_theme_constant_override(&"separation", separation)
	return b


static func margin(all: int) -> MarginContainer:
	var m: MarginContainer = MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		m.add_theme_constant_override(side, all)
	return m


static func color(control: Control, color_name: StringName) -> Color:
	return control.get_theme_color(color_name, TTokens.COLORS_TYPE)


static func overlay_host(from: Node) -> Control:
	var n: Node = from
	while n != null:
		if n is Control and n.is_in_group(OVERLAY_GROUP):
			return n as Control
		n = n.get_parent()
	if from != null and from.is_inside_tree():
		var hosts: Array[Node] = from.get_tree().get_nodes_in_group(OVERLAY_GROUP)
		if not hosts.is_empty():
			return hosts[hosts.size() - 1] as Control
	return null


static func device_scale() -> float:
	if DisplayServer.get_name() == "headless":
		return 1.0
	if OS.has_feature("android"):
		return clampf(DisplayServer.screen_get_dpi() / 160.0, 1.0, 4.0)
	return clampf(DisplayServer.screen_get_scale(), 1.0, 4.0)


static func apply_window_scale(window: Window, user_scale: float) -> void:
	var factor: float = maxf(0.5, device_scale() * user_scale)
	var physical: Vector2i = window.size
	if physical.x <= 0 or physical.y <= 0:
		return
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	window.content_scale_factor = 1.0
	var logical: Vector2i = Vector2i(maxi(1, roundi(physical.x / factor)), maxi(1, roundi(physical.y / factor)))
	if window.content_scale_size != logical:
		window.content_scale_size = logical


static func relative_time(unix_seconds: int, now: int = -1) -> String:
	var current: int = now if now >= 0 else int(Time.get_unix_time_from_system())
	var delta: int = maxi(0, current - unix_seconds)
	if delta < 60:
		return _tr(&"UI_TIME_NOW")
	if delta < 3600:
		var m: int = int(delta / 60.0)
		return _tr(&"UI_TIME_MINUTE") if m == 1 else _tr(&"UI_TIME_MINUTES").format({"count": m})
	if delta < 86400:
		var h: int = int(delta / 3600.0)
		return _tr(&"UI_TIME_HOUR") if h == 1 else _tr(&"UI_TIME_HOURS").format({"count": h})
	var d: int = int(delta / 86400.0)
	if d == 1:
		return _tr(&"UI_TIME_YESTERDAY")
	if d < 30:
		return _tr(&"UI_TIME_DAYS").format({"count": d})
	var date: Dictionary = Time.get_date_dict_from_unix_time(unix_seconds)
	const MONTHS: Array[StringName] = [&"UI_MONTH_JAN", &"UI_MONTH_FEB", &"UI_MONTH_MAR", &"UI_MONTH_APR", &"UI_MONTH_MAY",
		&"UI_MONTH_JUN", &"UI_MONTH_JUL", &"UI_MONTH_AUG", &"UI_MONTH_SEP", &"UI_MONTH_OCT", &"UI_MONTH_NOV", &"UI_MONTH_DEC"]
	return _tr(&"UI_TIME_DATE").format({"month": _tr(MONTHS[int(date["month"]) - 1]), "day": int(date["day"]),
		"year": int(date["year"])})


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))


static func pretty_path(path: String) -> String:
	var home: String = OS.get_environment("HOME")
	if not home.is_empty() and path.begins_with(home):
		return "~" + path.substr(home.length())
	return path
