class_name TesseraTouchPad
extends Control
## On-screen Switch-style controller for touch screens. Each control presses the same pad_* input
## actions as the keyboard and gamepads (TPad), so the game cannot tell them apart. Place it in a
## CanvasLayer with full-rect anchors; it keeps clear of the screen's safe area in both orientations.
## With HD menus (tessera/ui/render_mode "hd") it covers the whole window and its sizes count in
## density-independent pixels of the screen times HD_UNIT, whatever the window's scaling (the title
## and the map scale the window differently: the pad keeps its size and place); in pixel mode they
## count in pixels of the game.

const GROUP: StringName = &"tessera_touch_pad"
const DEFAULT_BUTTONS: int = (1 << TPad.A) | (1 << TPad.B) | (1 << TPad.X) | (1 << TPad.PLUS) \
		| (1 << TPad.MINUS) | (1 << TPad.DPAD_UP) | (1 << TPad.DPAD_DOWN) | (1 << TPad.DPAD_LEFT) \
		| (1 << TPad.DPAD_RIGHT)

const VISIBLE_SETTING: String = "tessera/input/touch/visible_buttons"
const SIZE_SCALES: PackedFloat32Array = [0.75, 1.0, 1.35]
const HD_UNIT: float = 2.0
const MIN_TOUCH_DP: float = 48.0

const _BUTTON: int = 0
const _DPAD: int = 1
const _STICK: int = 2
const _STRENGTH_STEP: float = 1.0 / 32.0

## The game's own pad (`TTouchControls`): it lives in the screen's pixels (`TesseraTouchLayer`), laid
## out once from the physical screen, and only a new screen size or safe area lays it out again. A pad that is not, placed in a map scene (older projects),
## hands over to it on a touch screen: it leaves, so the one pad of the game is the one shown.
var global: bool = false
## Show the pad even without a touch screen (for testing on desktop).
@export var show_without_touchscreen: bool = false
## Buttons shown on screen. Any d-pad or stick direction shows that whole d-pad or stick. Scenes that
## keep the default use the project setting tessera/input/touch/visible_buttons when it exists.
@export_flags("A", "B", "X", "Y", "L", "R", "ZL", "ZR", "+", "−", "L stick click", "R stick click",
		"D-pad ↑", "D-pad ↓", "D-pad ←", "D-pad →", "L stick ↑", "L stick ↓", "L stick ←", "L stick →",
		"R stick ↑", "R stick ↓", "R stick ←", "R stick →") var visible_buttons: int = DEFAULT_BUTTONS:
	set(value):
		visible_buttons = value
		_relayout()
## Size of every control: 0.75 small, 1 medium, 1.35 large (SIZE_SCALES); players pick it in the
## controls menu.
@export_range(0.5, 2.0, 0.05) var touch_scale: float = 1.0:
	set(value):
		touch_scale = clampf(value, 0.25, 4.0)
		_relayout()
## Radius of the d-pad, before touch_scale.
@export var pad_radius: float = 26.0
## Radius of each stick, before touch_scale.
@export var stick_radius: float = 22.0
## Radius of the face and shoulder buttons, before touch_scale.
@export var button_radius: float = 11.0
## Radius of +, − and the stick clicks, before touch_scale.
@export var small_button_radius: float = 7.0
## Distance from the edges of the safe area, before touch_scale.
@export var margin: float = 8.0
## Space between controls, before touch_scale.
@export var spacing: float = 4.0
## Opacity of the controls at rest; held controls draw twice as opaque.
@export_range(0.0, 1.0) var opacity: float = 0.25

var _kind: PackedInt32Array = PackedInt32Array()
var _first: PackedInt32Array = PackedInt32Array()
var _center: PackedVector2Array = PackedVector2Array()
var _radius: PackedFloat32Array = PackedFloat32Array()
var _touch: PackedInt32Array = PackedInt32Array()
var _knob: PackedVector2Array = PackedVector2Array()
var _pressed: PackedByteArray = PackedByteArray()
var _strength: PackedFloat32Array = PackedFloat32Array()
var _min_hit: float = 0.0
var _laid_out_for: Array = []


static func project_buttons() -> int:
	if ProjectSettings.has_setting(VISIBLE_SETTING):
		var value: Variant = ProjectSettings.get_setting(VISIBLE_SETTING)
		if value is int:
			return value
		var mask: int = 0
		for id: int in TGameInput.parse_buttons(value):
			mask |= 1 << id
		return mask
	return DEFAULT_BUTTONS


static func scale_for_size(index: int) -> float:
	return SIZE_SCALES[clampi(index, 0, SIZE_SCALES.size() - 1)]


func _init() -> void:
	_pressed.resize(TPad.COUNT)
	_strength.resize(TPad.COUNT)
	visible_buttons = project_buttons()


func set_size_preset(index: int) -> void:
	touch_scale = scale_for_size(index)


func unit() -> float:
	if global:
		return touch_scale * HD_UNIT * TRuntimeTheme.device_scale()
	if TesseraWorldView.render_mode() != "hd" and not OS.has_feature("mobile"):
		return touch_scale
	var dp: float = TRuntimeTheme.dp_of(get_viewport()) if is_inside_tree() else 1.0
	return touch_scale * HD_UNIT * dp


func _ready() -> void:
	if not global and _in_map() and TTouchControls.wanted():
		TTouchControls.ensure(get_tree())
		queue_free()
		return
	add_to_group(GROUP)
	TInputBindings.shared()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = show_without_touchscreen or DisplayServer.is_touchscreen_available()
	get_viewport().size_changed.connect(_relayout)
	_relayout()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_RESIZED:
			_relayout()
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_EXIT_TREE, \
				NOTIFICATION_APPLICATION_PAUSED:
			release_all()
		NOTIFICATION_VISIBILITY_CHANGED:
			if not is_visible_in_tree():
				release_all()


func _in_map() -> bool:
	var node: Node = get_parent()
	while node != null:
		if node is TesseraMap:
			return true
		node = node.get_parent()
	return false


func button_position(id: int) -> Vector2:
	for w: int in _kind.size():
		var first: int = _first[w]
		if _kind[w] == _BUTTON and first == id:
			return _center[w]
		if _kind[w] != _BUTTON and id >= first and id < first + 4:
			return _center[w] + _direction_vector(id - first) * _radius[w] * 0.8
	return Vector2.INF


func is_held(id: int) -> bool:
	return TPad.is_valid(id) and _pressed[id] != 0


func release_all() -> void:
	for w: int in _touch.size():
		_touch[w] = -1
		_knob[w] = Vector2.ZERO
	for id: int in TPad.COUNT:
		if _pressed[id] != 0:
			_emit(id, false, 0.0)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		var w: int = _widget_of_touch(touch.index)
		if touch.pressed and w < 0:
			w = _hit(_to_local(touch.position))
			if w >= 0:
				_touch[w] = touch.index
				_update_widget(w, _to_local(touch.position))
				get_viewport().set_input_as_handled()
		elif not touch.pressed and w >= 0:
			_release_widget(w)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		var w: int = _widget_of_touch(drag.index)
		if w >= 0:
			_update_widget(w, _to_local(drag.position))
			get_viewport().set_input_as_handled()


func _to_local(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p


func _widget_of_touch(index: int) -> int:
	return _touch.find(index)


func _hit(p: Vector2) -> int:
	var best: int = -1
	var best_score: float = INF
	for w: int in _kind.size():
		var reach: float = maxf(_radius[w] * (1.3 if _kind[w] == _BUTTON else 1.5), _min_hit)
		var score: float = p.distance_to(_center[w]) / reach
		if score <= 1.0 and score < best_score and _touch[w] < 0:
			best = w
			best_score = score
	return best


func _update_widget(w: int, p: Vector2) -> void:
	var first: int = _first[w]
	match _kind[w]:
		_BUTTON:
			_emit(first, true, 1.0)
		_DPAD:
			var v: Vector2 = p - _center[w]
			var held: int = -1
			if v.length() >= _radius[w] * 0.25:
				if absf(v.x) > absf(v.y):
					held = 3 if v.x > 0.0 else 2
				else:
					held = 1 if v.y > 0.0 else 0
			for i: int in 4:
				if i == held:
					_emit(first + i, true, 1.0)
				elif _pressed[first + i] != 0:
					_emit(first + i, false, 0.0)
		_STICK:
			var v: Vector2 = (p - _center[w]) / _radius[w]
			if v.length() > 1.0:
				v = v.normalized()
			_knob[w] = v * _radius[w]
			_emit_axis(first, maxf(-v.y, 0.0))
			_emit_axis(first + 1, maxf(v.y, 0.0))
			_emit_axis(first + 2, maxf(-v.x, 0.0))
			_emit_axis(first + 3, maxf(v.x, 0.0))
	queue_redraw()


func _release_widget(w: int) -> void:
	_touch[w] = -1
	_knob[w] = Vector2.ZERO
	var count: int = 1 if _kind[w] == _BUTTON else 4
	for i: int in count:
		if _pressed[_first[w] + i] != 0:
			_emit(_first[w] + i, false, 0.0)
	queue_redraw()


func _emit_axis(id: int, raw: float) -> void:
	var action: StringName = TPad.action(id)
	var deadzone: float = InputMap.action_get_deadzone(action) if InputMap.has_action(action) else TInputBindings.STICK_DEADZONE
	if raw >= deadzone and raw > 0.0:
		var s: float = 1.0 if deadzone >= 1.0 else clampf(inverse_lerp(deadzone, 1.0, raw), 0.0, 1.0)
		_emit(id, true, s)
	elif _pressed[id] != 0:
		_emit(id, false, 0.0)


func _emit(id: int, pressed: bool, value: float) -> void:
	var q: float = snappedf(value, _STRENGTH_STEP) if pressed else 0.0
	if (_pressed[id] != 0) == pressed and is_equal_approx(_strength[id], q):
		return
	_pressed[id] = 1 if pressed else 0
	_strength[id] = q
	var e: InputEventAction = InputEventAction.new()
	e.action = TPad.action(id)
	e.pressed = pressed
	e.strength = q
	Input.parse_input_event(e)


func _group_first(id: int) -> int:
	if TPad.is_dpad(id):
		return TPad.DPAD_UP
	if id >= TPad.LSTICK_UP and id <= TPad.LSTICK_RIGHT:
		return TPad.LSTICK_UP
	if id >= TPad.RSTICK_UP:
		return TPad.RSTICK_UP
	return id


func _group_shown(id: int) -> bool:
	var first: int = _group_first(id)
	if first == id and not (TPad.is_dpad(id) or TPad.is_stick(id)):
		return visible_buttons & (1 << id) != 0
	return visible_buttons & (0xF << first) != 0


func _has(id: int) -> bool:
	return visible_buttons & (1 << id) != 0


func _direction_vector(i: int) -> Vector2:
	match i:
		0:
			return Vector2.UP
		1:
			return Vector2.DOWN
		2:
			return Vector2.LEFT
	return Vector2.RIGHT


## The game's pad: the physical screen (the window on a desktop) within the safe area and the game's
## picture (a 16:9 game draws nothing outside it), in window pixels, which is this pad's local space.
func _screen_area() -> Rect2:
	var window_pos: Vector2 = Vector2(DisplayServer.window_get_position())
	var bounds: Rect2 = Rect2(Vector2.ZERO, size)
	if OS.has_feature("mobile"):
		bounds = Rect2(-window_pos, Vector2(DisplayServer.screen_get_size()))
	var root: Window = get_tree().root
	var picture: Rect2 = root.get_final_transform() * root.get_visible_rect()
	if bounds.intersection(picture).has_area():
		bounds = bounds.intersection(picture)
	var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
	if safe.has_area():
		safe.position -= window_pos
		var clipped: Rect2 = bounds.intersection(safe)
		if clipped.has_area():
			return clipped
	return bounds


func _safe_rect() -> Rect2:
	if global:
		return _screen_area()
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	if not is_inside_tree():
		return rect
	var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
	var window: Rect2 = Rect2(Vector2(DisplayServer.window_get_position()), Vector2(DisplayServer.window_get_size()))
	if safe.size.x <= 0.0 or safe.size.y <= 0.0 or window.size.x <= 0.0:
		return rect
	safe.position -= window.position
	var to_local: Transform2D = get_screen_transform().affine_inverse()
	var a: Vector2 = to_local * safe.position
	var b: Vector2 = to_local * safe.end
	var local: Rect2 = Rect2(a, Vector2.ZERO).expand(b)
	var clipped: Rect2 = rect.intersection(local)
	return clipped if clipped.has_area() else rect


func _relayout() -> void:
	if global and is_inside_tree():
		var key: Array = [_screen_area(), unit(), visible_buttons]
		if key == _laid_out_for:
			return
		_laid_out_for = key
	release_all()
	_kind.clear()
	_first.clear()
	_center.clear()
	_radius.clear()
	if size.x <= 0.0 or size.y <= 0.0:
		_sync_state()
		return
	var u: float = unit()
	var dp: float = TRuntimeTheme.device_scale() if global else (TRuntimeTheme.dp_of(get_viewport()) if is_inside_tree() else 0.0)
	_min_hit = MIN_TOUCH_DP * 0.5 * dp
	var area: Rect2 = _safe_rect().grow(-margin * u)
	var gap: float = spacing * u
	var br: float = button_radius * u
	var sr: float = small_button_radius * u
	var pr: float = pad_radius * u
	var str_r: float = stick_radius * u
	var left_x: float = area.position.x
	var right_x: float = area.end.x
	var bottom: float = area.end.y
	var y: float = bottom
	var column: float = 0.0
	var lstick_center: Vector2 = Vector2.INF
	if _group_shown(TPad.DPAD_UP):
		_add(_DPAD, TPad.DPAD_UP, Vector2(left_x + pr, y - pr), pr)
		y -= pr * 2.0 + gap
		column = pr * 2.0
	if _group_shown(TPad.LSTICK_UP):
		lstick_center = Vector2(left_x + maxf(str_r, column * 0.5), y - str_r)
		_add(_STICK, TPad.LSTICK_UP, lstick_center, str_r)
		y -= str_r * 2.0 + gap
		column = maxf(column, str_r * 2.0)
	if column <= 0.0:
		column = br * 2.0
	var inner_left: float = left_x + column + gap + sr
	if _has(TPad.L):
		_add(_BUTTON, TPad.L, Vector2(left_x + br, y - br), br)
	if _has(TPad.ZL):
		_add(_BUTTON, TPad.ZL, Vector2(left_x + br * 3.0 + gap, y - br), br)
	if _has(TPad.MINUS):
		_add(_BUTTON, TPad.MINUS, Vector2(inner_left, bottom - sr), sr)
	if _has(TPad.LSTICK_CLICK):
		var cy: float = lstick_center.y - str_r + sr if lstick_center != Vector2.INF else bottom - sr * 3.0 - gap
		_add(_BUTTON, TPad.LSTICK_CLICK, Vector2(inner_left, cy), sr)
	y = bottom
	column = 0.0
	var spread: float = br * 2.1
	if _has(TPad.A) or _has(TPad.B) or _has(TPad.X) or _has(TPad.Y):
		var c: Vector2 = Vector2(right_x - spread - br, y - spread - br)
		if _has(TPad.A):
			_add(_BUTTON, TPad.A, c + Vector2(spread, 0.0), br)
		if _has(TPad.B):
			_add(_BUTTON, TPad.B, c + Vector2(0.0, spread), br)
		if _has(TPad.X):
			_add(_BUTTON, TPad.X, c + Vector2(0.0, -spread), br)
		if _has(TPad.Y):
			_add(_BUTTON, TPad.Y, c + Vector2(-spread, 0.0), br)
		y -= (spread + br) * 2.0 + gap
		column = (spread + br) * 2.0
	var rstick_center: Vector2 = Vector2.INF
	if _group_shown(TPad.RSTICK_UP):
		rstick_center = Vector2(right_x - maxf(str_r, column * 0.5), y - str_r)
		_add(_STICK, TPad.RSTICK_UP, rstick_center, str_r)
		y -= str_r * 2.0 + gap
		column = maxf(column, str_r * 2.0)
	if column <= 0.0:
		column = br * 2.0
	var inner_right: float = right_x - column - gap - sr
	if _has(TPad.R):
		_add(_BUTTON, TPad.R, Vector2(right_x - br, y - br), br)
	if _has(TPad.ZR):
		_add(_BUTTON, TPad.ZR, Vector2(right_x - br * 3.0 - gap, y - br), br)
	if _has(TPad.PLUS):
		_add(_BUTTON, TPad.PLUS, Vector2(inner_right, bottom - sr), sr)
	if _has(TPad.RSTICK_CLICK):
		var cy: float = rstick_center.y - str_r + sr if rstick_center != Vector2.INF else bottom - sr * 3.0 - gap
		_add(_BUTTON, TPad.RSTICK_CLICK, Vector2(inner_right, cy), sr)
	_sync_state()
	queue_redraw()


func _add(kind: int, first: int, center: Vector2, radius: float) -> void:
	if global:
		center = center.round()
	_kind.append(kind)
	_first.append(first)
	_center.append(center)
	_radius.append(radius)


func _sync_state() -> void:
	var n: int = _kind.size()
	_touch.resize(n)
	_touch.fill(-1)
	_knob.resize(n)
	_knob.fill(Vector2.ZERO)


func _draw() -> void:
	var base: Color = Color(1, 1, 1, opacity)
	var lit: Color = Color(1, 1, 1, minf(opacity * 2.0, 1.0))
	var text: Color = Color(0, 0, 0, minf(opacity * 2.4, 1.0))
	var font: Font = get_theme_default_font()
	for w: int in _kind.size():
		var c: Vector2 = _center[w]
		var r: float = _radius[w]
		var first: int = _first[w]
		match _kind[w]:
			_BUTTON:
				draw_circle(c, r, lit if _pressed[first] != 0 else base)
				_draw_label(font, c, r, TPad.label(first) if first < TPad.LSTICK_CLICK else "", text)
			_DPAD:
				draw_circle(c, r, base)
				for i: int in 4:
					draw_circle(c + _direction_vector(i) * r * 0.6, r * 0.28, lit if _pressed[first + i] != 0 else base)
			_STICK:
				draw_circle(c, r, base)
				draw_circle(c + _knob[w], r * 0.45, lit if _touch[w] >= 0 else base)


func _draw_label(font: Font, c: Vector2, r: float, label: String, color: Color) -> void:
	if font == null or label.is_empty():
		return
	var font_size: int = maxi(6, int(r * 1.1))
	var ascent: float = font.get_ascent(font_size)
	var descent: float = font.get_descent(font_size)
	draw_string(font, Vector2(c.x - r, c.y + (ascent - descent) * 0.5), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0,
		font_size, color)
