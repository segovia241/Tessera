class_name TRuntimeTheme
extends RefCounted
## Small theme for in-game menus, sized in density-independent pixels of the viewport they draw in:
## the window with HD menus, the game's low base resolution in pixel mode. Sizes come from how many
## window pixels one viewport pixel covers, so touch targets stay at least 48 dp and text readable.
@warning_ignore_start("integer_division")

const TITLE: StringName = &"MenuTitle"
const SECTION: StringName = &"MenuSection"
const HINT: StringName = &"MenuHint"
const ERROR: StringName = &"MenuError"
const PRIMARY: StringName = &"MenuPrimaryButton"
const DANGER: StringName = &"MenuDangerButton"

const BACKGROUND: Color = Color(0.08, 0.09, 0.12, 0.96)
const SURFACE: Color = Color(0.16, 0.18, 0.23, 1.0)
const SURFACE_HOVER: Color = Color(0.21, 0.24, 0.3, 1.0)
const SURFACE_PRESSED: Color = Color(0.12, 0.13, 0.17, 1.0)
const BORDER: Color = Color(0.32, 0.36, 0.44, 1.0)
const TEXT: Color = Color(0.94, 0.95, 0.97, 1.0)
const TEXT_MUTED: Color = Color(0.66, 0.7, 0.78, 1.0)
const ACCENT: Color = Color(0.31, 0.55, 0.95, 1.0)
const DANGER_COLOR: Color = Color(0.82, 0.29, 0.27, 1.0)
const ERROR_TEXT: Color = Color(1.0, 0.56, 0.52, 1.0)
const SCRIM: Color = Color(0.0, 0.0, 0.0, 0.55)

var dp: float = 1.0
var font_size: int = 16
var unit: float = 1.0
var touch: int = 48
var spacing: int = 8
var gutter: int = 16
var max_width: int = 520
var safe_margins: Rect2 = Rect2()
var theme: Theme


static func device_scale() -> float:
	if DisplayServer.get_name() == "headless":
		return 1.0
	if OS.has_feature("android"):
		return clampf(DisplayServer.screen_get_dpi() / 160.0, 1.0, 4.0)
	return clampf(DisplayServer.screen_get_scale(), 1.0, 4.0)


static func configured_window_size() -> Vector2:
	var w: int = ProjectSettings.get_setting("display/window/size/window_width_override", 0)
	var h: int = ProjectSettings.get_setting("display/window/size/window_height_override", 0)
	if w <= 0 or h <= 0:
		w = ProjectSettings.get_setting("display/window/size/viewport_width", 1152)
		h = ProjectSettings.get_setting("display/window/size/viewport_height", 648)
	return Vector2(w, h)


static func physical_size(viewport: Viewport) -> Vector2:
	var logical: Vector2 = viewport.get_visible_rect().size
	var window: Window = viewport.get_window()
	if DisplayServer.get_name() == "headless" and not TesseraWorldView.is_hd(viewport):
		return configured_window_size()
	return Vector2(window.size) if window != null else logical


static func stretch_of(viewport: Viewport) -> float:
	var logical: Vector2 = viewport.get_visible_rect().size
	var physical: Vector2 = physical_size(viewport)
	if logical.x > 0.0 and logical.y > 0.0 and physical.x > 0.0 and physical.y > 0.0:
		return maxf(minf(physical.x / logical.x, physical.y / logical.y), 0.01)
	return 1.0


static func dp_of(viewport: Viewport) -> float:
	var view: TesseraWorldView = TesseraWorldView.active(viewport.get_tree()) if viewport.is_inside_tree() else null
	var device: float = view.device_scale() if view != null and TesseraWorldView.is_hd(viewport) else device_scale()
	return device / stretch_of(viewport)


static func for_viewport(viewport: Viewport, min_font_size: int = 8) -> TRuntimeTheme:
	var t: TRuntimeTheme = TRuntimeTheme.new()
	var physical: Vector2 = physical_size(viewport)
	var stretch: float = stretch_of(viewport)
	t.dp = dp_of(viewport)
	t.font_size = maxi(min_font_size, roundi(16.0 * t.dp))
	t.unit = t.font_size / 16.0
	t.spacing = maxi(2, roundi(8.0 * t.unit))
	t.touch = maxi(ceili(48.0 * t.dp), t.font_size + t.spacing * 2)
	t.gutter = maxi(4, roundi(16.0 * t.unit))
	t.max_width = roundi(520.0 * t.unit)
	if OS.has_feature("mobile") and physical.x > 0.0:
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		var window_pos: Vector2 = Vector2(DisplayServer.window_get_position())
		var left: float = maxf(0.0, safe.position.x - window_pos.x) / stretch
		var top: float = maxf(0.0, safe.position.y - window_pos.y) / stretch
		var right: float = maxf(0.0, window_pos.x + physical.x - safe.end.x) / stretch
		var bottom: float = maxf(0.0, window_pos.y + physical.y - safe.end.y) / stretch
		t.safe_margins = Rect2(left, top, right, bottom)
	t.theme = t.build()
	return t


func build() -> Theme:
	var th: Theme = Theme.new()
	th.default_font_size = font_size
	var radius: int = maxi(1, roundi(8.0 * unit))
	var pad: int = maxi(2, roundi(12.0 * unit))
	th.set_color(&"font_color", &"Label", TEXT)
	th.set_constant(&"separation", &"VBoxContainer", spacing)
	th.set_constant(&"separation", &"HBoxContainer", spacing)
	th.set_constant(&"line_spacing", &"Label", 0)
	th.set_stylebox(&"panel", &"PanelContainer", _box(BACKGROUND, radius * 2, pad, BORDER))
	th.set_type_variation(TITLE, &"Label")
	th.set_font_size(&"font_size", TITLE, roundi(font_size * 1.25))
	th.set_type_variation(SECTION, &"Label")
	th.set_color(&"font_color", SECTION, ACCENT.lightened(0.35))
	th.set_type_variation(HINT, &"Label")
	th.set_color(&"font_color", HINT, TEXT_MUTED)
	th.set_type_variation(ERROR, &"Label")
	th.set_color(&"font_color", ERROR, ERROR_TEXT)
	_button(th, &"Button", SURFACE, SURFACE_HOVER, ACCENT.darkened(0.55), radius, pad)
	th.set_type_variation(PRIMARY, &"Button")
	_button(th, PRIMARY, ACCENT, ACCENT.lightened(0.12), ACCENT.darkened(0.3), radius, pad)
	th.set_type_variation(DANGER, &"Button")
	_button(th, DANGER, DANGER_COLOR, DANGER_COLOR.lightened(0.12), DANGER_COLOR.darkened(0.2), radius, pad)
	var field: StyleBoxFlat = _box(SURFACE_PRESSED, radius, pad, BORDER)
	field.content_margin_top = 0
	field.content_margin_bottom = 0
	var focus: StyleBoxFlat = _box(SURFACE_PRESSED, radius, pad, ACCENT)
	focus.content_margin_top = 0
	focus.content_margin_bottom = 0
	th.set_stylebox(&"normal", &"LineEdit", field)
	th.set_stylebox(&"focus", &"LineEdit", focus)
	th.set_stylebox(&"read_only", &"LineEdit", field)
	th.set_color(&"font_color", &"LineEdit", TEXT)
	th.set_color(&"font_readonly_color", &"LineEdit", TEXT_MUTED)
	th.set_color(&"font_placeholder_color", &"LineEdit", TEXT_MUTED.darkened(0.2))
	th.set_color(&"caret_color", &"LineEdit", TEXT)
	th.set_color(&"selection_color", &"LineEdit", ACCENT.darkened(0.3))
	th.set_constant(&"minimum_character_width", &"LineEdit", 4)
	return th


func _button(th: Theme, type: StringName, normal: Color, hover: Color, pressed: Color, radius: int, pad: int) -> void:
	var n: StyleBoxFlat = _box(normal, radius, pad, Color.TRANSPARENT)
	th.set_stylebox(&"normal", type, n)
	th.set_stylebox(&"hover", type, _box(hover, radius, pad, Color.TRANSPARENT))
	th.set_stylebox(&"pressed", type, _box(pressed, radius, pad, ACCENT))
	th.set_stylebox(&"hover_pressed", type, _box(pressed, radius, pad, ACCENT))
	var disabled: StyleBoxFlat = _box(normal.darkened(0.45), radius, pad, Color.TRANSPARENT)
	th.set_stylebox(&"disabled", type, disabled)
	th.set_stylebox(&"focus", type, _box(Color.TRANSPARENT, radius, pad, ACCENT))
	for c: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
		th.set_color(c, type, TEXT)
	th.set_color(&"font_disabled_color", type, TEXT_MUTED.darkened(0.3))


func _box(color: Color, radius: int, pad: int, border: Color) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = maxi(1, pad / 3)
	s.content_margin_bottom = maxi(1, pad / 3)
	if border.a > 0.0:
		s.set_border_width_all(maxi(1, roundi(unit)))
		s.border_color = border
		s.draw_center = color.a > 0.0
	return s
