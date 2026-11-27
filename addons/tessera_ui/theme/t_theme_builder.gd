class_name TThemeBuilder
extends RefCounted
## Builds the global Tessera Theme from a [TPalette] and [TTokens]. The saved themes are generated
## by [code]tools/ui/build_theme.gd[/code]; never edit the .tres files by hand.

var palette: TPalette
var theme: Theme
var _font: Font
var _font_medium: Font
var _font_bold: Font


func _init(p: TPalette) -> void:
	palette = p


static func build_light() -> Theme:
	return TThemeBuilder.new(TPalette.light()).build()


static func build_dark() -> Theme:
	return TThemeBuilder.new(TPalette.dark()).build()


func build() -> Theme:
	theme = Theme.new()
	_fonts()
	_colors()
	_buttons()
	_button_variations()
	_toggles()
	_fields()
	_labels()
	_panels()
	_scroll()
	_lists()
	_popups()
	_misc()
	return theme


## The dense theme of tool screens: controls `TTokens.DENSE_HEIGHT` high with the small font, small
## radius and quiet borders; fields sit darker than the panel; secondary buttons are outlined; the
## segmented control becomes a row of tabs underlined in the accent; lists are tighter.
## It is the whole app theme with those overrides, so a screen that sets it still finds every
## other style.
func build_dense() -> Theme:
	build()
	var p: TPalette = palette
	var r: int = TTokens.RADIUS_DENSE
	var mv: float = maxf(4.0, ceil((TTokens.DENSE_HEIGHT - control_height(TTokens.FONT_SMALL)) / 2.0))
	var mh: float = float(TTokens.SPACE_M)
	var field_bg: Color = p.background
	for type_name: StringName in [&"Button", &"OptionButton", &"LineEdit", &"ItemList", &"CheckBox", &"CheckButton", &"SpinBox"]:
		theme.set_font_size("font_size", type_name, TTokens.FONT_SMALL)
	theme.set_font("font", &"Button", _font_medium)
	styles(&"Button", button_states(
		box(p.surface_2, p.border, 1, r, mh, mv),
		box(p.surface_3, p.border_strong, 1, r, mh, mv),
		box(p.surface_3, p.border_strong, 1, r, mh, mv),
		box(p.surface_2, p.border, 1, r, mh, mv), r))
	button_colors(&"Button", p.text, p.text, p.text_disabled)
	constants(&"Button", {"h_separation": TTokens.SPACE_S, "icon_max_width": 18, "outline_size": 0})

	var opt: Dictionary = {}
	var states: Dictionary = {
		"normal": box(field_bg, p.border, 1, r, 10, mv),
		"hover": box(field_bg, p.border_strong, 1, r, 10, mv),
		"pressed": box(field_bg, p.accent, 1, r, 10, mv),
		"disabled": box(p.surface_2, p.border, 1, r, 10, mv),
	}
	for key: String in states:
		var s: StyleBoxFlat = states[key]
		s.content_margin_right = 30
		opt[key] = s
		var m: StyleBoxFlat = s.duplicate()
		m.content_margin_right = 10
		m.content_margin_left = 30
		opt[key + "_mirrored"] = m
	opt["focus"] = focus_ring(r)
	styles(&"OptionButton", opt)
	button_colors(&"OptionButton", p.text, p.text, p.text_disabled)
	theme.set_font("font", &"OptionButton", _font)
	constants(&"OptionButton", {"arrow_margin": 10, "h_separation": TTokens.SPACE_S, "modulate_arrow": 0, "icon_max_width": 24})
	icons(&"OptionButton", {"arrow": icon(&"chevron_down", 14, p.text_3)})

	var focus: StyleBoxFlat = box(field_bg, p.accent, 1, r, 10, mv)
	styles(&"LineEdit", {
		"normal": box(field_bg, p.border, 1, r, 10, mv),
		"focus": focus,
		"read_only": box(p.surface_2, p.border, 1, r, 10, mv),
	})
	colors(&"LineEdit", {
		"font_color": p.text, "font_selected_color": p.text, "font_uneditable_color": p.text_3,
		"font_placeholder_color": p.text_3, "caret_color": p.accent,
		"selection_color": Color(p.accent, 0.25), "clear_button_color": p.text_3,
		"clear_button_color_pressed": p.accent,
	})
	constants(&"LineEdit", {"caret_width": 2, "minimum_character_width": 3})

	variation(TTokens.PRIMARY_BUTTON, &"Button")
	styles(TTokens.PRIMARY_BUTTON, button_states(
		box(p.accent, Color.TRANSPARENT, 0, r, mh, mv), box(p.accent_hover, Color.TRANSPARENT, 0, r, mh, mv),
		box(p.accent_pressed, Color.TRANSPARENT, 0, r, mh, mv), box(Color(p.accent, 0.4), Color.TRANSPARENT, 0, r, mh, mv), r))
	button_colors(TTokens.PRIMARY_BUTTON, p.on_accent, p.on_accent, Color(p.on_accent, 0.7))
	theme.set_font("font", TTokens.PRIMARY_BUTTON, _font_medium)

	variation(TTokens.SECONDARY_BUTTON, &"Button")
	styles(TTokens.SECONDARY_BUTTON, button_states(
		box(Color.TRANSPARENT, p.border, 1, r, mh, mv),
		box(p.accent_soft, Color(p.accent, 0.5), 1, r, mh, mv),
		box(p.accent_soft.lerp(p.accent, 0.2), p.accent, 1, r, mh, mv),
		box(Color.TRANSPARENT, p.border, 1, r, mh, mv), r))
	button_colors(TTokens.SECONDARY_BUTTON, p.accent_text, p.accent_text, p.text_disabled)
	theme.set_font("font", TTokens.SECONDARY_BUTTON, _font_medium)

	variation(TTokens.FLAT_BUTTON, &"Button")
	styles(TTokens.FLAT_BUTTON, button_states(
		empty(TTokens.SPACE_S, mv), box(p.surface_2, Color.TRANSPARENT, 0, r, TTokens.SPACE_S, mv),
		box(p.accent_soft, Color.TRANSPARENT, 0, r, TTokens.SPACE_S, mv), empty(TTokens.SPACE_S, mv), r))
	button_colors(TTokens.FLAT_BUTTON, p.text_2, p.text, p.text_disabled)
	colors(TTokens.FLAT_BUTTON, {"font_pressed_color": p.accent_text, "font_hover_pressed_color": p.accent_text})

	var iv: float = float(TTokens.DENSE_HEIGHT - 18) / 2.0
	variation(TTokens.ICON_BUTTON, &"Button")
	styles(TTokens.ICON_BUTTON, button_states(
		empty(iv, iv), box(p.surface_2, Color.TRANSPARENT, 0, r, iv, iv),
		box(p.accent_soft, Color.TRANSPARENT, 0, r, iv, iv), empty(iv, iv), r))
	button_colors(TTokens.ICON_BUTTON, p.text_2, p.text, p.text_disabled)
	colors(TTokens.ICON_BUTTON, {"icon_pressed_color": p.accent_text, "icon_hover_pressed_color": p.accent_text})

	var tv: float = maxf(4.0, ceil((TTokens.DENSE_HEIGHT + 4 - control_height(TTokens.FONT_SMALL)) / 2.0))
	var tab_on: StyleBoxFlat = box(Color.TRANSPARENT, p.accent, 0, 0, mh, tv)
	tab_on.border_width_bottom = 2
	variation(TTokens.SEGMENT_BUTTON, &"Button")
	styles(TTokens.SEGMENT_BUTTON, {
		"normal": empty(mh, tv), "hover": box(Color(p.text, 0.04), Color.TRANSPARENT, 0, r, mh, tv),
		"pressed": tab_on, "hover_pressed": tab_on, "disabled": empty(mh, tv), "focus": focus_ring(r),
	})
	button_colors(TTokens.SEGMENT_BUTTON, p.text_2, p.text, p.text_disabled)
	colors(TTokens.SEGMENT_BUTTON, {"font_pressed_color": p.text, "font_hover_pressed_color": p.text})
	theme.set_font("font", TTokens.SEGMENT_BUTTON, _font_medium)
	theme.set_font_size("font_size", TTokens.SEGMENT_BUTTON, TTokens.FONT_SMALL)
	var strip: StyleBoxFlat = box(Color.TRANSPARENT, p.border, 0, 0, 0, 0)
	strip.border_width_bottom = 1
	variation(TTokens.SEGMENTED_BAR, &"PanelContainer")
	styles(TTokens.SEGMENTED_BAR, {"panel": strip})

	var sel: StyleBoxFlat = box(p.accent_soft, Color.TRANSPARENT, 0, r, TTokens.SPACE_S, TTokens.SPACE_XS)
	styles(&"ItemList", {
		"panel": box(Color.TRANSPARENT, Color.TRANSPARENT, 0, r, 2, 2),
		"focus": empty(), "selected": sel, "selected_focus": sel,
		"hovered": box(p.surface_2, Color.TRANSPARENT, 0, r, TTokens.SPACE_S, TTokens.SPACE_XS),
		"cursor": empty(), "cursor_unfocused": empty(),
	})
	colors(&"ItemList", {"font_color": p.text_2, "font_selected_color": p.accent_text, "font_hovered_color": p.text, "guide_color": Color.TRANSPARENT})
	constants(&"ItemList", {"v_separation": 6, "h_separation": TTokens.SPACE_S})

	for type_name: StringName in [&"CheckBox", &"CheckButton"]:
		var toggle_hover: StyleBoxFlat = box(p.surface_2, Color.TRANSPARENT, 0, r, TTokens.SPACE_XS, 2)
		styles(type_name, {
			"normal": empty(TTokens.SPACE_XS, 2), "pressed": empty(TTokens.SPACE_XS, 2), "disabled": empty(TTokens.SPACE_XS, 2),
			"hover": toggle_hover, "hover_pressed": toggle_hover, "focus": focus_ring(r),
		})

	_label_variation(TTokens.SECONDARY_TEXT, _font, TTokens.FONT_SMALL, p.text_2)
	_label_variation(TTokens.FIELD_LABEL, _font_medium, TTokens.FONT_SMALL, p.text_2)
	return theme


func control_height(font_size: int) -> int:
	return int(ceil(_font.get_height(font_size)))


func touch_margin(font_size: int, target: int) -> float:
	return maxf(6.0, ceil((target - control_height(font_size)) / 2.0))


static func box(bg: Color, border_color: Color = Color.TRANSPARENT, border_width: int = 0,
		radius: int = TTokens.RADIUS_M, margin_h: float = TTokens.SPACE_L,
		margin_v: float = TTokens.SPACE_S) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border_color
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = margin_h
	s.content_margin_right = margin_h
	s.content_margin_top = margin_v
	s.content_margin_bottom = margin_v
	s.anti_aliasing = true
	s.corner_detail = 8
	return s


static func empty(margin_h: float = 0.0, margin_v: float = 0.0) -> StyleBoxEmpty:
	var s: StyleBoxEmpty = StyleBoxEmpty.new()
	s.content_margin_left = margin_h
	s.content_margin_right = margin_h
	s.content_margin_top = margin_v
	s.content_margin_bottom = margin_v
	return s


func focus_ring(radius: int) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = Color(palette.accent, 0.7)
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius + 2)
	s.set_expand_margin_all(2)
	s.anti_aliasing = true
	return s


func with_shadow(s: StyleBoxFlat, size: int, offset_y: float) -> StyleBoxFlat:
	s.shadow_color = palette.shadow
	s.shadow_size = size
	s.shadow_offset = Vector2(0, offset_y)
	return s


## Theme icons are scalable SVG textures: crisp at any UI scale and saved at their own size (an
## ImageTexture's size override is lost when the theme is saved).
func icon(icon_name: StringName, size: int, color: Color) -> Texture2D:
	return DPITexture.create_from_string(TIcons.svg(icon_name, size, color, 2.4), 1.0)


func svg_texture(svg: String, _w: int, _h: int) -> Texture2D:
	return DPITexture.create_from_string(svg, 1.0)


func styles(type_name: StringName, map: Dictionary) -> void:
	for key: String in map:
		theme.set_stylebox(key, type_name, map[key])


func colors(type_name: StringName, map: Dictionary) -> void:
	for key: String in map:
		theme.set_color(key, type_name, map[key])


func constants(type_name: StringName, map: Dictionary) -> void:
	for key: String in map:
		theme.set_constant(key, type_name, map[key])


func icons(type_name: StringName, map: Dictionary) -> void:
	for key: String in map:
		theme.set_icon(key, type_name, map[key])


func variation(name: StringName, base: StringName) -> void:
	theme.set_type_variation(name, base)


func button_colors(type_name: StringName, normal: Color, active: Color, disabled: Color) -> void:
	colors(type_name, {
		"font_color": normal, "font_hover_color": active, "font_pressed_color": active,
		"font_hover_pressed_color": active, "font_focus_color": normal, "font_disabled_color": disabled,
		"icon_normal_color": normal, "icon_hover_color": active, "icon_pressed_color": active,
		"icon_hover_pressed_color": active, "icon_focus_color": normal, "icon_disabled_color": disabled,
	})


func button_states(normal: StyleBox, hover: StyleBox, pressed: StyleBox, disabled: StyleBox, radius: int) -> Dictionary:
	return {
		"normal": normal, "hover": hover, "pressed": pressed, "hover_pressed": pressed,
		"disabled": disabled, "focus": focus_ring(radius),
	}


func _fonts() -> void:
	var base: Font = load(TTokens.FONT_PATH) as Font
	if base == null:
		base = ThemeDB.fallback_font
	_font = _weighted(base, TTokens.WEIGHT_REGULAR)
	_font_medium = _weighted(base, TTokens.WEIGHT_MEDIUM)
	_font_bold = _weighted(base, TTokens.WEIGHT_BOLD)
	theme.default_font = _font
	theme.default_font_size = TTokens.FONT_BODY


func _weighted(base: Font, weight: int) -> Font:
	if not base is FontFile:
		return base
	var f: FontVariation = FontVariation.new()
	f.base_font = base
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return f


func _colors() -> void:
	var p: TPalette = palette
	colors(TTokens.COLORS_TYPE, {
		"background": p.background, "surface": p.surface, "surface_2": p.surface_2,
		"surface_3": p.surface_3, "sunken": p.sunken, "border": p.border,
		"border_strong": p.border_strong, "text": p.text, "text_2": p.text_2, "text_3": p.text_3,
		"accent": p.accent, "accent_soft": p.accent_soft, "accent_text": p.accent_text,
		"on_accent": p.on_accent, "danger": p.danger, "success": p.success, "warning": p.warning,
		"grid_line": p.grid_line, "toast_action": p.toast_action, "toast_bg": p.toast_bg, "toast_text": p.toast_text,
	})
	for i: int in p.avatars.size():
		theme.set_color("avatar_%d" % i, TTokens.COLORS_TYPE, p.avatars[i])
	theme.set_constant("avatar_count", TTokens.COLORS_TYPE, p.avatars.size())
	theme.set_constant("dark", TTokens.COLORS_TYPE, 1 if p.is_dark else 0)


func _buttons() -> void:
	var p: TPalette = palette
	var mh: float = float(TTokens.SPACE_L + 2)
	var mv: float = touch_margin(TTokens.FONT_BODY, TTokens.TOUCH_MIN)
	var r: int = TTokens.RADIUS_M
	styles(&"Button", button_states(
		box(p.surface, p.border_strong, 1, r, mh, mv),
		box(p.surface_2, p.border_strong, 1, r, mh, mv),
		box(p.surface_3, p.border_strong, 1, r, mh, mv),
		box(p.surface_2, p.border, 1, r, mh, mv), r))
	button_colors(&"Button", p.text, p.text, p.text_disabled)
	theme.set_font("font", &"Button", _font_medium)
	constants(&"Button", {"h_separation": TTokens.SPACE_S, "icon_max_width": TTokens.ICON_SIZE, "outline_size": 0})

	var opt: Dictionary = {}
	var states: Dictionary = {
		"normal": box(p.surface, p.border_strong, 1, r, mh, mv),
		"hover": box(p.surface_2, p.border_strong, 1, r, mh, mv),
		"pressed": box(p.surface_3, p.border_strong, 1, r, mh, mv),
		"disabled": box(p.surface_2, p.border, 1, r, mh, mv),
	}
	for key: String in states:
		var s: StyleBoxFlat = states[key]
		s.content_margin_right = 40
		opt[key] = s
		var m: StyleBoxFlat = s.duplicate()
		m.content_margin_right = mh
		m.content_margin_left = 40
		opt[key + "_mirrored"] = m
	opt["focus"] = focus_ring(r)
	styles(&"OptionButton", opt)
	button_colors(&"OptionButton", p.text, p.text, p.text_disabled)
	constants(&"OptionButton", {"arrow_margin": TTokens.SPACE_M, "h_separation": TTokens.SPACE_S, "modulate_arrow": 1})
	icons(&"OptionButton", {"arrow": icon(&"chevron_down", 18, Color.WHITE)})

	styles(&"MenuButton", button_states(
		empty(mh, mv), box(p.surface_2, Color.TRANSPARENT, 0, r, mh, mv),
		box(p.surface_3, Color.TRANSPARENT, 0, r, mh, mv), empty(mh, mv), r))
	button_colors(&"MenuButton", p.text, p.text, p.text_disabled)

	styles(&"LinkButton", {"focus": focus_ring(4)})
	colors(&"LinkButton", {"font_color": p.accent_text, "font_hover_color": p.accent_hover,
		"font_pressed_color": p.accent_pressed, "font_focus_color": p.accent_text})


func _button_variations() -> void:
	var p: TPalette = palette
	var mh: float = float(TTokens.SPACE_XL - 2)
	var mv: float = touch_margin(TTokens.FONT_BODY, TTokens.TOUCH_MIN)
	var r: int = TTokens.RADIUS_M

	variation(TTokens.PRIMARY_BUTTON, &"Button")
	styles(TTokens.PRIMARY_BUTTON, button_states(
		with_shadow(box(p.accent, Color.TRANSPARENT, 0, r, mh, mv), 3, 1),
		with_shadow(box(p.accent_hover, Color.TRANSPARENT, 0, r, mh, mv), 5, 2),
		box(p.accent_pressed, Color.TRANSPARENT, 0, r, mh, mv),
		box(Color(p.accent, 0.4), Color.TRANSPARENT, 0, r, mh, mv), r))
	button_colors(TTokens.PRIMARY_BUTTON, p.on_accent, p.on_accent, Color(p.on_accent, 0.7))
	theme.set_font("font", TTokens.PRIMARY_BUTTON, _font_bold)

	variation(TTokens.SECONDARY_BUTTON, &"Button")
	styles(TTokens.SECONDARY_BUTTON, button_states(
		box(p.accent_soft, Color.TRANSPARENT, 0, r, mh, mv),
		box(p.accent_soft.lerp(p.accent, 0.12), Color.TRANSPARENT, 0, r, mh, mv),
		box(p.accent_soft.lerp(p.accent, 0.24), Color.TRANSPARENT, 0, r, mh, mv),
		box(p.surface_2, Color.TRANSPARENT, 0, r, mh, mv), r))
	button_colors(TTokens.SECONDARY_BUTTON, p.accent_text, p.accent_text, p.text_disabled)
	theme.set_font("font", TTokens.SECONDARY_BUTTON, _font_bold)

	var ms: float = float(TTokens.SPACE_S)
	variation(TTokens.SLOT_BUTTON, &"Button")
	styles(TTokens.SLOT_BUTTON, button_states(
		box(p.accent_soft, Color.TRANSPARENT, 0, r, ms, mv),
		box(p.accent_soft.lerp(p.accent, 0.12), Color.TRANSPARENT, 0, r, ms, mv),
		box(p.accent_soft.lerp(p.accent, 0.24), Color.TRANSPARENT, 0, r, ms, mv),
		box(p.surface_2, Color.TRANSPARENT, 0, r, ms, mv), r))
	button_colors(TTokens.SLOT_BUTTON, p.accent_text, p.accent_text, p.text_disabled)
	theme.set_font("font", TTokens.SLOT_BUTTON, _font_bold)

	variation(TTokens.DANGER_BUTTON, &"Button")
	styles(TTokens.DANGER_BUTTON, button_states(
		box(p.danger, Color.TRANSPARENT, 0, r, mh, mv),
		box(p.danger_hover, Color.TRANSPARENT, 0, r, mh, mv),
		box(p.danger_hover.darkened(0.15), Color.TRANSPARENT, 0, r, mh, mv),
		box(Color(p.danger, 0.4), Color.TRANSPARENT, 0, r, mh, mv), r))
	button_colors(TTokens.DANGER_BUTTON, Color.WHITE, Color.WHITE, Color(1, 1, 1, 0.7))
	theme.set_font("font", TTokens.DANGER_BUTTON, _font_bold)

	variation(TTokens.FLAT_BUTTON, &"Button")
	styles(TTokens.FLAT_BUTTON, button_states(
		empty(TTokens.SPACE_L, mv),
		box(p.surface_2, Color.TRANSPARENT, 0, r, TTokens.SPACE_L, mv),
		box(p.surface_3, Color.TRANSPARENT, 0, r, TTokens.SPACE_L, mv),
		empty(TTokens.SPACE_L, mv), r))
	button_colors(TTokens.FLAT_BUTTON, p.text_2, p.text, p.text_disabled)

	var iv: float = float(TTokens.TOUCH_MIN - TTokens.ICON_SIZE) / 2.0
	variation(TTokens.ICON_BUTTON, &"Button")
	styles(TTokens.ICON_BUTTON, button_states(
		empty(iv, iv),
		box(p.surface_2, Color.TRANSPARENT, 0, r, iv, iv),
		box(p.surface_3, Color.TRANSPARENT, 0, r, iv, iv),
		empty(iv, iv), r))
	button_colors(TTokens.ICON_BUTTON, p.text_2, p.text, p.text_disabled)

	var fv: float = float(TTokens.SPACE_L)
	variation(TTokens.FAB_BUTTON, &"Button")
	styles(TTokens.FAB_BUTTON, button_states(
		with_shadow(box(p.accent, Color.TRANSPARENT, 0, TTokens.RADIUS_L, TTokens.SPACE_L, fv), 10, 4),
		with_shadow(box(p.accent_hover, Color.TRANSPARENT, 0, TTokens.RADIUS_L, TTokens.SPACE_L, fv), 12, 5),
		with_shadow(box(p.accent_pressed, Color.TRANSPARENT, 0, TTokens.RADIUS_L, TTokens.SPACE_L, fv), 6, 2),
		box(Color(p.accent, 0.4), Color.TRANSPARENT, 0, TTokens.RADIUS_L, TTokens.SPACE_L, fv), TTokens.RADIUS_L))
	button_colors(TTokens.FAB_BUTTON, p.on_accent, p.on_accent, Color(p.on_accent, 0.7))
	theme.set_font("font", TTokens.FAB_BUTTON, _font_bold)

	var sv: float = touch_margin(TTokens.FONT_SMALL, TTokens.TOUCH_MIN - 6)
	var sr: int = TTokens.RADIUS_S
	variation(TTokens.SEGMENT_BUTTON, &"Button")
	var sh: float = float(TTokens.SPACE_S + 2)
	var seg_on: StyleBoxFlat = with_shadow(box(p.surface if not p.is_dark else p.surface_3, Color.TRANSPARENT, 0, sr, sh, sv), 2, 1)
	styles(TTokens.SEGMENT_BUTTON, {
		"normal": empty(sh, sv),
		"hover": box(Color(p.text, 0.05), Color.TRANSPARENT, 0, sr, sh, sv),
		"pressed": seg_on, "hover_pressed": seg_on, "disabled": empty(sh, sv),
		"focus": focus_ring(sr),
	})
	button_colors(TTokens.SEGMENT_BUTTON, p.text_2, p.text, p.text_disabled)
	colors(TTokens.SEGMENT_BUTTON, {"font_pressed_color": p.text, "font_hover_pressed_color": p.text})
	theme.set_font("font", TTokens.SEGMENT_BUTTON, _font_medium)
	theme.set_font_size("font_size", TTokens.SEGMENT_BUTTON, TTokens.FONT_SMALL)

	variation(TTokens.TOAST_BUTTON, &"Button")
	styles(TTokens.TOAST_BUTTON, button_states(
		empty(TTokens.SPACE_M, mv),
		box(Color(p.toast_action, 0.14), Color.TRANSPARENT, 0, TTokens.RADIUS_S, TTokens.SPACE_M, mv),
		box(Color(p.toast_action, 0.24), Color.TRANSPARENT, 0, TTokens.RADIUS_S, TTokens.SPACE_M, mv),
		empty(TTokens.SPACE_M, mv), TTokens.RADIUS_S))
	button_colors(TTokens.TOAST_BUTTON, p.toast_action, p.toast_action, p.text_disabled)
	theme.set_font("font", TTokens.TOAST_BUTTON, _font_bold)


func _switch_svg(on: bool, disabled: bool) -> String:
	var p: TPalette = palette
	var track: Color = p.accent if on else p.surface_3
	var knob: Color = Color.WHITE
	if disabled:
		track = Color(track, 0.5)
		knob = Color(knob, 0.7)
	var cx: float = 30.0 if on else 14.0
	return ("<svg xmlns='http://www.w3.org/2000/svg' width='44' height='28'>"
		+ "<rect x='1' y='3' width='42' height='22' rx='11' fill='#%s' fill-opacity='%s' stroke='#%s' stroke-width='%s'/>"
			% [track.to_html(false), str(track.a), p.border_strong.to_html(false), "0" if on else "1"]
		+ "<circle cx='%s' cy='14' r='8' fill='#%s' fill-opacity='%s'/></svg>" % [cx, knob.to_html(false), str(knob.a)])


func _check_svg(checked: bool, disabled: bool, radio: bool) -> String:
	var p: TPalette = palette
	var fill: Color = p.accent if checked else p.surface
	var stroke: Color = p.accent if checked else p.border_strong
	if disabled:
		fill = Color(fill, 0.5)
		stroke = Color(stroke, 0.5)
	var shape: String = ""
	if radio:
		shape = "<circle cx='11' cy='11' r='9' fill='#%s' fill-opacity='%s' stroke='#%s' stroke-width='1.6'/>" % [fill.to_html(false), str(fill.a), stroke.to_html(false)]
		if checked:
			shape += "<circle cx='11' cy='11' r='4' fill='#ffffff'/>"
	else:
		shape = "<rect x='2' y='2' width='18' height='18' rx='5' fill='#%s' fill-opacity='%s' stroke='#%s' stroke-width='1.6'/>" % [fill.to_html(false), str(fill.a), stroke.to_html(false)]
		if checked:
			shape += "<path d='M6.5 11.3l3 3 6-6.3' fill='none' stroke='#ffffff' stroke-width='2.2' stroke-linecap='round' stroke-linejoin='round'/>"
	return "<svg xmlns='http://www.w3.org/2000/svg' width='22' height='22'>%s</svg>" % shape


func _toggles() -> void:
	var p: TPalette = palette
	var mv: float = touch_margin(TTokens.FONT_BODY, TTokens.TOUCH_MIN)
	for type_name: StringName in [&"CheckBox", &"CheckButton"]:
		var hover: StyleBoxFlat = box(p.surface_2, Color.TRANSPARENT, 0, TTokens.RADIUS_S, TTokens.SPACE_S, mv)
		styles(type_name, {
			"normal": empty(TTokens.SPACE_S, mv), "pressed": empty(TTokens.SPACE_S, mv),
			"disabled": empty(TTokens.SPACE_S, mv), "hover": hover, "hover_pressed": hover,
			"focus": focus_ring(TTokens.RADIUS_S),
		})
		colors(type_name, {
			"font_color": p.text, "font_pressed_color": p.text, "font_hover_color": p.text,
			"font_hover_pressed_color": p.text, "font_focus_color": p.text, "font_disabled_color": p.text_disabled,
		})
		constants(type_name, {"h_separation": TTokens.SPACE_M})
	var check_icons: Dictionary = {
		"checked": svg_texture(_check_svg(true, false, false), 22, 22),
		"unchecked": svg_texture(_check_svg(false, false, false), 22, 22),
		"checked_disabled": svg_texture(_check_svg(true, true, false), 22, 22),
		"unchecked_disabled": svg_texture(_check_svg(false, true, false), 22, 22),
		"radio_checked": svg_texture(_check_svg(true, false, true), 22, 22),
		"radio_unchecked": svg_texture(_check_svg(false, false, true), 22, 22),
		"radio_checked_disabled": svg_texture(_check_svg(true, true, true), 22, 22),
		"radio_unchecked_disabled": svg_texture(_check_svg(false, true, true), 22, 22),
	}
	icons(&"CheckBox", check_icons)
	icons(&"PopupMenu", check_icons)
	var on: Texture2D = svg_texture(_switch_svg(true, false), 44, 28)
	var off: Texture2D = svg_texture(_switch_svg(false, false), 44, 28)
	var on_d: Texture2D = svg_texture(_switch_svg(true, true), 44, 28)
	var off_d: Texture2D = svg_texture(_switch_svg(false, true), 44, 28)
	icons(&"CheckButton", {
		"checked": on, "unchecked": off, "checked_disabled": on_d, "unchecked_disabled": off_d,
		"checked_mirrored": on, "unchecked_mirrored": off, "checked_disabled_mirrored": on_d,
		"unchecked_disabled_mirrored": off_d,
	})


func _fields() -> void:
	var p: TPalette = palette
	var mv: float = touch_margin(TTokens.FONT_BODY, TTokens.TOUCH_MIN)
	var r: int = TTokens.RADIUS_M
	var focus: StyleBoxFlat = box(Color.TRANSPARENT, p.accent, 2, r, TTokens.SPACE_M + 2, mv)
	focus.draw_center = false
	styles(&"LineEdit", {
		"normal": box(p.surface, p.border_strong, 1, r, TTokens.SPACE_M + 2, mv),
		"focus": focus,
		"read_only": box(p.surface_2, p.border, 1, r, TTokens.SPACE_M + 2, mv),
	})
	colors(&"LineEdit", {
		"font_color": p.text, "font_selected_color": p.text, "font_uneditable_color": p.text_3,
		"font_placeholder_color": p.text_3, "caret_color": p.accent,
		"selection_color": Color(p.accent, 0.25), "clear_button_color": p.text_3,
		"clear_button_color_pressed": p.accent,
	})
	constants(&"LineEdit", {"caret_width": 2, "minimum_character_width": 6})

	variation(TTokens.LINE_EDIT_ERROR, &"LineEdit")
	var err_focus: StyleBoxFlat = box(Color.TRANSPARENT, p.danger, 2, r, TTokens.SPACE_M + 2, mv)
	err_focus.draw_center = false
	styles(TTokens.LINE_EDIT_ERROR, {
		"normal": box(p.surface, p.danger, 2, r, TTokens.SPACE_M + 2, mv),
		"focus": err_focus,
	})

	var text_focus: StyleBoxFlat = box(Color.TRANSPARENT, p.accent, 2, r, TTokens.SPACE_M, TTokens.SPACE_S)
	text_focus.draw_center = false
	styles(&"TextEdit", {
		"normal": box(p.surface, p.border_strong, 1, r, TTokens.SPACE_M, TTokens.SPACE_S),
		"focus": text_focus,
		"read_only": box(p.surface_2, p.border, 1, r, TTokens.SPACE_M, TTokens.SPACE_S),
	})
	colors(&"TextEdit", {
		"background_color": Color.TRANSPARENT, "font_color": p.text, "font_selected_color": p.text,
		"font_readonly_color": p.text_2, "font_placeholder_color": p.text_3,
		"selection_color": Color(p.accent, 0.25), "current_line_color": Color(p.text, 0.03),
		"caret_color": p.accent,
	})

	var track: StyleBoxFlat = box(p.surface_3, Color.TRANSPARENT, 0, TTokens.RADIUS_PILL, 0, 3)
	var fill: StyleBoxFlat = box(p.accent, Color.TRANSPARENT, 0, TTokens.RADIUS_PILL, 0, 3)
	styles(&"HSlider", {"slider": track, "grabber_area": fill, "grabber_area_highlight": fill})
	var grabber: Texture2D = svg_texture("<svg xmlns='http://www.w3.org/2000/svg' width='22' height='22'><circle cx='11' cy='11' r='9' fill='#ffffff' stroke='#%s' stroke-width='2'/></svg>" % p.accent.to_html(false), 22, 22)
	icons(&"HSlider", {"grabber": grabber, "grabber_highlight": grabber, "grabber_disabled": grabber})

	styles(&"ProgressBar", {
		"background": box(p.surface_3, Color.TRANSPARENT, 0, TTokens.RADIUS_PILL, 0, 3),
		"fill": box(p.accent, Color.TRANSPARENT, 0, TTokens.RADIUS_PILL, 0, 3),
	})
	colors(&"ProgressBar", {"font_color": p.text})


func _label_variation(name: StringName, font: Font, size: int, color: Color) -> void:
	variation(name, &"Label")
	theme.set_font("font", name, font)
	theme.set_font_size("font_size", name, size)
	theme.set_color("font_color", name, color)


func _labels() -> void:
	var p: TPalette = palette
	colors(&"Label", {"font_color": p.text, "font_shadow_color": Color.TRANSPARENT, "font_outline_color": Color.TRANSPARENT})
	constants(&"Label", {"line_spacing": 3})
	_label_variation(TTokens.DISPLAY, _font_bold, TTokens.FONT_DISPLAY, p.text)
	_label_variation(TTokens.TITLE, _font_bold, TTokens.FONT_TITLE, p.text)
	_label_variation(TTokens.SUBTITLE, _font_bold, TTokens.FONT_SUBTITLE, p.text)
	_label_variation(TTokens.BODY_STRONG, _font_medium, TTokens.FONT_BODY, p.text)
	_label_variation(TTokens.SECONDARY_TEXT, _font, TTokens.FONT_BODY, p.text_2)
	_label_variation(TTokens.CAPTION, _font, TTokens.FONT_CAPTION, p.text_3)
	_label_variation(TTokens.FIELD_LABEL, _font_medium, TTokens.FONT_SMALL, p.text_2)
	_label_variation(TTokens.ERROR_TEXT, _font_medium, TTokens.FONT_CAPTION, p.danger_text)
	_label_variation(TTokens.APP_BAR_TITLE, _font_bold, TTokens.FONT_SUBTITLE, p.text)
	_label_variation(TTokens.CARD_TITLE, _font_bold, TTokens.FONT_BODY + 1, p.text)
	_label_variation(TTokens.DIALOG_TITLE, _font_bold, TTokens.FONT_SUBTITLE + 2, p.text)
	_label_variation(TTokens.TOAST_TEXT, _font_medium, TTokens.FONT_SMALL, p.toast_text)


func _panel_variation(name: StringName, style: StyleBox) -> void:
	variation(name, &"PanelContainer")
	theme.set_stylebox("panel", name, style)


func _panels() -> void:
	var p: TPalette = palette
	styles(&"Panel", {"panel": box(p.background, Color.TRANSPARENT, 0, 0, 0, 0)})
	styles(&"PanelContainer", {"panel": empty()})
	_panel_variation(TTokens.BACKGROUND, box(p.background, Color.TRANSPARENT, 0, 0, 0, 0))
	_panel_variation(TTokens.SURFACE, box(p.surface, Color.TRANSPARENT, 0, 0, 0, 0))

	var card_shadow: int = 8 if p.is_dark else 6
	_panel_variation(TTokens.CARD, with_shadow(box(p.surface, p.border, 1, TTokens.RADIUS_L, TTokens.SPACE_L, TTokens.SPACE_L), card_shadow, 2))
	_panel_variation(TTokens.CARD_FLUSH, with_shadow(box(p.surface, p.border, 1, TTokens.RADIUS_L, TTokens.SPACE_XS, TTokens.SPACE_XS), card_shadow, 2))
	_panel_variation(TTokens.CARD_HOVER, with_shadow(box(p.surface, p.border_strong, 1, TTokens.RADIUS_L, TTokens.SPACE_L, TTokens.SPACE_L), card_shadow + 6, 4))
	_panel_variation(TTokens.CARD_PRESSED, with_shadow(box(p.surface_2, p.accent, 1, TTokens.RADIUS_L, TTokens.SPACE_L, TTokens.SPACE_L), 2, 1))

	var lv: float = float(TTokens.SPACE_M)
	_panel_variation(TTokens.LIST_ITEM, box(Color.TRANSPARENT, Color.TRANSPARENT, 0, TTokens.RADIUS_M, TTokens.SPACE_M, lv))
	_panel_variation(TTokens.LIST_ITEM_HOVER, box(p.surface_2, Color.TRANSPARENT, 0, TTokens.RADIUS_M, TTokens.SPACE_M, lv))
	_panel_variation(TTokens.LIST_ITEM_PRESSED, box(p.accent_soft, Color.TRANSPARENT, 0, TTokens.RADIUS_M, TTokens.SPACE_M, lv))

	var bar: StyleBoxFlat = box(p.surface, p.border, 0, 0, TTokens.SPACE_S, TTokens.SPACE_S)
	bar.border_width_bottom = 1
	_panel_variation(TTokens.APP_BAR, bar)
	var toolbar: StyleBoxFlat = box(p.surface, p.border, 0, 0, TTokens.SPACE_S, TTokens.SPACE_XS)
	toolbar.border_width_bottom = 1
	_panel_variation(TTokens.TOOLBAR, toolbar)
	var side: StyleBoxFlat = box(p.surface, p.border, 0, 0, TTokens.SPACE_L, TTokens.SPACE_L)
	side.border_width_left = 1
	_panel_variation(TTokens.SIDEBAR, side)
	var sheet: StyleBoxFlat = with_shadow(box(p.surface, p.border, 0, TTokens.RADIUS_XL, TTokens.SPACE_L, TTokens.SPACE_S), 16, -2)
	sheet.corner_radius_bottom_left = 0
	sheet.corner_radius_bottom_right = 0
	sheet.border_width_top = 1
	_panel_variation(TTokens.BOTTOM_SHEET, sheet)
	_panel_variation(TTokens.DIALOG_PANEL, with_shadow(box(p.surface, p.border, 1, TTokens.RADIUS_XL, TTokens.SPACE_XL, TTokens.SPACE_XL), 24, 8))
	_panel_variation(TTokens.SHEET_PANEL, box(p.surface, Color.TRANSPARENT, 0, 0, TTokens.SPACE_L, TTokens.SPACE_S))
	_panel_variation(TTokens.SCRIM, box(p.scrim, Color.TRANSPARENT, 0, 0, 0, 0))
	_panel_variation(TTokens.TOAST_PANEL, with_shadow(box(p.toast_bg, Color.TRANSPARENT, 0, TTokens.RADIUS_M, TTokens.SPACE_L, TTokens.SPACE_XS), 12, 4))
	_panel_variation(TTokens.SEGMENTED_BAR, box(p.surface_2 if not p.is_dark else p.sunken, p.border, 1, TTokens.RADIUS_M, 3, 3))
	_panel_variation(TTokens.MAP_AREA, box(p.sunken, Color.TRANSPARENT, 0, 0, 0, 0))
	_panel_variation(TTokens.ICON_BADGE, box(p.accent_soft, Color.TRANSPARENT, 0, TTokens.RADIUS_PILL, TTokens.SPACE_L, TTokens.SPACE_L))

	constants(&"BoxContainer", {"separation": TTokens.SPACE_S})
	constants(&"VBoxContainer", {"separation": TTokens.SPACE_S})
	constants(&"HBoxContainer", {"separation": TTokens.SPACE_S})
	constants(&"GridContainer", {"h_separation": TTokens.SPACE_L, "v_separation": TTokens.SPACE_L})
	constants(&"MarginContainer", {"margin_left": 0, "margin_right": 0, "margin_top": 0, "margin_bottom": 0})
	styles(&"HSeparator", {"separator": _line(p.border, false)})
	styles(&"VSeparator", {"separator": _line(p.border, true)})
	constants(&"HSeparator", {"separation": TTokens.SPACE_L})
	constants(&"VSeparator", {"separation": TTokens.SPACE_L})


func _line(c: Color, vertical: bool) -> StyleBoxLine:
	var s: StyleBoxLine = StyleBoxLine.new()
	s.color = c
	s.thickness = 1
	s.vertical = vertical
	return s


func _scroll() -> void:
	var p: TPalette = palette
	for type_name: StringName in [&"VScrollBar", &"HScrollBar"]:
		var grab: StyleBoxFlat = box(Color(p.text, 0.22), Color.TRANSPARENT, 0, TTokens.RADIUS_PILL, 3, 3)
		var grab_hi: StyleBoxFlat = box(Color(p.text, 0.38), Color.TRANSPARENT, 0, TTokens.RADIUS_PILL, 3, 3)
		var grab_on: StyleBoxFlat = box(Color(p.accent, 0.7), Color.TRANSPARENT, 0, TTokens.RADIUS_PILL, 3, 3)
		for s: StyleBoxFlat in [grab, grab_hi, grab_on]:
			s.set_expand_margin_all(-2)
		styles(type_name, {
			"scroll": empty(3, 3), "scroll_focus": empty(3, 3),
			"grabber": grab, "grabber_highlight": grab_hi, "grabber_pressed": grab_on,
		})
	styles(&"ScrollContainer", {"panel": empty(), "focus": empty()})


func _lists() -> void:
	var p: TPalette = palette
	var sel: StyleBoxFlat = box(p.accent_soft, Color.TRANSPARENT, 0, TTokens.RADIUS_S, TTokens.SPACE_S, TTokens.SPACE_S)
	styles(&"ItemList", {
		"panel": box(p.surface, p.border, 1, TTokens.RADIUS_M, TTokens.SPACE_XS, TTokens.SPACE_XS),
		"focus": empty(), "selected": sel, "selected_focus": sel,
		"hovered": box(p.surface_2, Color.TRANSPARENT, 0, TTokens.RADIUS_S, TTokens.SPACE_S, TTokens.SPACE_S),
		"cursor": empty(), "cursor_unfocused": empty(),
	})
	colors(&"ItemList", {"font_color": p.text, "font_selected_color": p.accent_text, "font_hovered_color": p.text, "guide_color": Color.TRANSPARENT})
	constants(&"ItemList", {"v_separation": TTokens.SPACE_S, "h_separation": TTokens.SPACE_S})

	var tab_v: float = touch_margin(TTokens.FONT_SMALL, TTokens.TOUCH_MIN)
	var tab_sel: StyleBoxFlat = box(Color.TRANSPARENT, p.accent, 0, 0, TTokens.SPACE_L, tab_v)
	tab_sel.border_width_bottom = 3
	var tab_un: StyleBoxFlat = box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, TTokens.SPACE_L, tab_v)
	var tab_hover: StyleBoxFlat = box(p.surface_2, Color.TRANSPARENT, 0, TTokens.RADIUS_S, TTokens.SPACE_L, tab_v)
	for type_name: StringName in [&"TabBar", &"TabContainer"]:
		styles(type_name, {
			"tab_selected": tab_sel, "tab_unselected": tab_un, "tab_hovered": tab_hover,
			"tab_disabled": tab_un, "tab_focus": focus_ring(TTokens.RADIUS_S),
		})
		colors(type_name, {"font_selected_color": p.accent_text, "font_unselected_color": p.text_2,
			"font_hovered_color": p.text, "font_disabled_color": p.text_disabled})
		theme.set_font("font", type_name, _font_medium)
		theme.set_font_size("font_size", type_name, TTokens.FONT_SMALL)
	styles(&"TabContainer", {"panel": empty(), "tabbar_background": empty()})


func _popups() -> void:
	var p: TPalette = palette
	var pop: StyleBoxFlat = with_shadow(box(p.surface, p.border, 1, TTokens.RADIUS_M, TTokens.SPACE_XS, TTokens.SPACE_XS), 12, 4)
	styles(&"PopupMenu", {
		"panel": pop,
		"hover": box(p.surface_2, Color.TRANSPARENT, 0, TTokens.RADIUS_S, TTokens.SPACE_M, TTokens.SPACE_S),
		"separator": _line(p.border, false),
	})
	colors(&"PopupMenu", {"font_color": p.text, "font_hover_color": p.text, "font_disabled_color": p.text_disabled,
		"font_separator_color": p.text_3})
	constants(&"PopupMenu", {"v_separation": TTokens.SPACE_M, "h_separation": TTokens.SPACE_M, "item_start_padding": TTokens.SPACE_M, "item_end_padding": TTokens.SPACE_M})
	styles(&"PopupPanel", {"panel": pop})
	styles(&"TooltipPanel", {"panel": box(p.toast_bg, Color.TRANSPARENT, 0, TTokens.RADIUS_S, TTokens.SPACE_S + 2, TTokens.SPACE_XS + 2)})
	colors(&"TooltipLabel", {"font_color": p.toast_text})
	theme.set_font_size("font_size", &"TooltipLabel", TTokens.FONT_CAPTION)
	styles(&"AcceptDialog", {"panel": box(p.surface, Color.TRANSPARENT, 0, 0, TTokens.SPACE_L, TTokens.SPACE_L)})
	styles(&"Window", {"embedded_border": with_shadow(box(p.surface, p.border, 1, TTokens.RADIUS_L, 0, 0), 16, 4)})
	colors(&"Window", {"title_color": p.text})


func _misc() -> void:
	var p: TPalette = palette
	colors(&"RichTextLabel", {"default_color": p.text})
	styles(&"RichTextLabel", {"normal": empty(), "focus": empty()})
