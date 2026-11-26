class_name TMessageText
extends Control
## The text of a message box: it breaks the text into lines that fit its width, prints it letter
## by letter, waits with `PROMPT_*` states when its lines are full or a page ends, scrolls one
## line up and goes on, as the text printer of the GBA games does. `advance()` runs one frame.
## With `instant` on it shows a whole text at once and takes the size of that text (choices).

const GLYPH: int = 0
const STEP_PAUSE: int = 1
const STEP_WAIT: int = 2
const STEP_PAGE: int = 3
const STEP_SCROLL: int = 4

const PRINTING: int = 0
const PAUSED: int = 1
const WAITING: int = 2
const PROMPT_PAGE: int = 3
const PROMPT_SCROLL: int = 4
const SCROLLING: int = 5
const FINISHED: int = 6

const EVENT_LETTER: int = 1
const EVENT_ADVANCED: int = 2
const EVENT_FINISHED: int = 4

const CHANNEL_SHADER: Shader = preload("res://addons/tessera_runtime/message/message_text.gdshader")

## Show the whole text at once and take its size, instead of printing it letter by letter.
@export var instant: bool = false

var style: TMessageStyle = null
var state: int = FINISHED
var sped_up: bool = false

var _kinds: PackedInt32Array = PackedInt32Array()
var _codes: PackedInt32Array = PackedInt32Array()
var _xs: PackedInt32Array = PackedInt32Array()
var _lines: PackedInt32Array = PackedInt32Array()
var _colors: PackedColorArray = PackedColorArray()
var _shadows: PackedColorArray = PackedColorArray()
var _index: int = 0
var _page_start: int = 0
var _scrolled: int = 0
var _scroll_left: int = 0
var _scroll_pixels: int = 0
var _delay: int = 0
var _text_size: Vector2i = Vector2i.ZERO
var _cursor: Vector2i = Vector2i.ZERO
var _shadow_layer: Control = null


func _ready() -> void:
	clip_contents = not instant
	_shadow_layer = Control.new()
	_shadow_layer.show_behind_parent = true
	_shadow_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadow_layer.draw.connect(_draw_shadows)
	add_child(_shadow_layer, false, Node.INTERNAL_MODE_FRONT)


func apply_style(new_style: TMessageStyle) -> void:
	style = new_style
	var channels: bool = style != null and style.font_channels
	material = _channel_material(0) if channels else null
	if _shadow_layer != null:
		_shadow_layer.material = _channel_material(1) if channels else null
	_redraw()


func text_font() -> Font:
	if style != null and style.font != null:
		return style.font
	return get_theme_default_font()


func font_size() -> int:
	return style.font_size if style != null else 16


func line_height() -> int:
	return style.line_height if style != null else 20


func visible_lines() -> int:
	if instant:
		return 1 << 20
	var offset: int = style.text_offset.y if style != null else 0
	return maxi(1, int(size.y - offset + line_height() / 4.0) / line_height())


func set_message(text: String) -> void:
	_layout(TMessageParser.parse(text))
	_index = 0
	_page_start = 0
	_scrolled = 0
	_scroll_left = 0
	_scroll_pixels = 0
	_delay = 0
	sped_up = false
	state = PRINTING
	if instant:
		_index = _kinds.size()
		state = FINISHED
		update_minimum_size()
	elif _kinds.is_empty():
		state = FINISHED
	_redraw()


func clear() -> void:
	set_message("")


func is_finished() -> bool:
	return state == FINISHED


func is_prompting() -> bool:
	return state == PROMPT_PAGE or state == PROMPT_SCROLL


## Where the next letter would go, in this control's coordinates: the place of the waiting arrow.
func cursor_position() -> Vector2:
	var offset: Vector2i = style.text_offset if style != null else Vector2i.ZERO
	return Vector2(offset.x + _cursor.x, offset.y + (_cursor.y - _scrolled) * line_height())


## Letters shown at the moment, without the ones of pages already cleared.
func shown_text() -> String:
	var out: String = ""
	for i: int in range(_page_start, _index):
		if _kinds[i] == GLYPH and _lines[i] >= _scrolled:
			out += char(_codes[i])
	return out


## Lines shown at the moment, top to bottom.
func shown_lines() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for i: int in range(_page_start, _index):
		if _kinds[i] != GLYPH or _lines[i] < _scrolled:
			continue
		var row: int = _lines[i] - _scrolled
		while out.size() <= row:
			out.append("")
		out[row] += char(_codes[i])
	return out


## Runs one frame. `held`: a button or the pointer is down; `pressed`: it went down since the last
## frame; `speed`: the text speed option. Returns EVENT_* flags.
func advance(held: bool, pressed: bool, speed: int) -> int:
	var events: int = 0
	match state:
		FINISHED:
			return 0
		PAUSED:
			if _delay > 0:
				_delay -= 1
				return 0
			state = PRINTING
			return 0
		WAITING:
			if pressed:
				state = PRINTING
				events |= EVENT_ADVANCED
			return events
		PROMPT_PAGE:
			if pressed:
				_page_start = _index
				_scrolled = 0
				state = PRINTING
				events |= EVENT_ADVANCED
				_redraw()
			return events
		PROMPT_SCROLL:
			if pressed:
				_scroll_left = line_height()
				state = SCROLLING
				events |= EVENT_ADVANCED
			return events
		SCROLLING:
			var step: int = mini(_scroll_left, style.scroll_step(speed) if style != null else 2)
			_scroll_left -= step
			_scroll_pixels += step
			if _scroll_left <= 0:
				_scroll_pixels = 0
				_scrolled += 1
				state = PRINTING
			_redraw()
			return 0
	if held and sped_up:
		_delay = 0
	var frames: int = style.frames_per_char(speed) if style != null else 1
	if _delay > 0 and frames > 0:
		_delay -= 1
		if pressed:
			sped_up = true
			_delay = 0
		return 0
	_delay = frames
	while _index < _kinds.size():
		var kind: int = _kinds[_index]
		_index += 1
		if kind == GLYPH:
			_cursor = Vector2i(_xs[_index - 1] + _advance_of(_codes[_index - 1]), _lines[_index - 1])
			events |= EVENT_LETTER
			_redraw()
			break
		if kind == STEP_PAUSE:
			_delay = _codes[_index - 1]
			state = PAUSED
			return events
		if kind == STEP_WAIT:
			state = WAITING
			return events
		if kind == STEP_PAGE:
			state = PROMPT_PAGE
			return events
		if kind == STEP_SCROLL:
			state = PROMPT_SCROLL
			return events
	if _index >= _kinds.size() and state == PRINTING:
		state = FINISHED
		events |= EVENT_FINISHED
	return events


## Prints everything up to the next wait at once.
func skip() -> void:
	while state == PRINTING or state == PAUSED:
		_delay = 0
		if state == PAUSED:
			state = PRINTING
		advance(false, false, 0)


func _get_minimum_size() -> Vector2:
	return Vector2(_text_size) if instant else Vector2.ZERO


func _advance_of(code: int) -> int:
	var spacing: int = style.letter_spacing if style != null else 0
	return ceili(text_font().get_char_size(code, font_size()).x) + spacing


func _layout(ops: Array[TMessageParser.Op]) -> void:
	_kinds = PackedInt32Array()
	_codes = PackedInt32Array()
	_xs = PackedInt32Array()
	_lines = PackedInt32Array()
	_colors = PackedColorArray()
	_shadows = PackedColorArray()
	_cursor = Vector2i.ZERO
	var default_color: Color = style.text_color if style != null else Color.BLACK
	var default_shadow: Color = style.shadow_color if style != null else Color(0, 0, 0, 0)
	var color: Color = default_color
	var shadow: Color = default_shadow
	var width: int = 0 if instant else int(size.x) - (style.text_offset.x if style != null else 0)
	var rows: int = visible_lines()
	var x: int = 0
	var line: int = 0
	var scrolled: int = 0
	var widest: int = 0
	var last_line: int = 0
	var word_start: bool = true
	var wrapped: bool = false
	var count: int = ops.size()
	for i: int in count:
		var op: TMessageParser.Op = ops[i]
		match op.kind:
			TMessageParser.NEWLINE:
				line += 1
				x = 0
				word_start = true
				wrapped = false
				if line - scrolled >= rows:
					_push(STEP_SCROLL, 0, 0, line, color, shadow)
					scrolled += 1
			TMessageParser.PAGE:
				_push(STEP_PAGE, 0, 0, line, color, shadow)
				line = 0
				scrolled = 0
				x = 0
				word_start = true
				wrapped = false
			TMessageParser.PAUSE:
				_push(STEP_PAUSE, op.number, x, line, color, shadow)
			TMessageParser.WAIT:
				_push(STEP_WAIT, 0, x, line, color, shadow)
			TMessageParser.COLOR:
				color = default_color if op.name == TMessageParser.DEFAULT_COLOR or style == null else style.color_named(op.name, default_color)
			TMessageParser.SHADOW:
				shadow = default_shadow if op.name == TMessageParser.DEFAULT_COLOR or style == null else style.color_named(op.name, default_shadow)
			TMessageParser.CHAR:
				var is_space: bool = op.code == 32
				var step: int = _advance_of(op.code)
				var needed: int = step
				if not is_space and word_start:
					needed = _word_width(ops, i)
				if width > 0 and x > 0 and not is_space and x + (needed if word_start else step) > width:
					line += 1
					x = 0
					wrapped = true
					if line - scrolled >= rows:
						_push(STEP_SCROLL, 0, 0, line, color, shadow)
						scrolled += 1
				if is_space and x == 0 and wrapped:
					word_start = true
					continue
				wrapped = false
				_push(GLYPH, op.code, x, line, color, shadow)
				x += step
				widest = maxi(widest, x)
				last_line = maxi(last_line, line)
				word_start = is_space
	_text_size = Vector2i(widest, (last_line + 1) * line_height()) if not _kinds.is_empty() else Vector2i(0, line_height())


func _word_width(ops: Array[TMessageParser.Op], from: int) -> int:
	var total: int = 0
	for i: int in range(from, ops.size()):
		var op: TMessageParser.Op = ops[i]
		if op.kind == TMessageParser.NEWLINE or op.kind == TMessageParser.PAGE:
			break
		if op.kind != TMessageParser.CHAR:
			continue
		if op.code == 32:
			break
		total += _advance_of(op.code)
	return total


func _push(kind: int, code: int, x: int, line: int, color: Color, shadow: Color) -> void:
	_kinds.append(kind)
	_codes.append(code)
	_xs.append(x)
	_lines.append(line)
	_colors.append(color)
	_shadows.append(shadow)


func _channel_material(channel: int) -> ShaderMaterial:
	var shader_material: ShaderMaterial = ShaderMaterial.new()
	shader_material.shader = CHANNEL_SHADER
	shader_material.set_shader_parameter(&"channel", channel)
	return shader_material


func _redraw() -> void:
	queue_redraw()
	if _shadow_layer != null:
		_shadow_layer.queue_redraw()


func _draw() -> void:
	_draw_glyphs(get_canvas_item(), false)


func _draw_shadows() -> void:
	if style == null:
		return
	_draw_glyphs(_shadow_layer.get_canvas_item(), true)


func _draw_glyphs(canvas: RID, shadows: bool) -> void:
	var font: Font = text_font()
	if font == null:
		return
	var channels: bool = style != null and style.font_channels
	var size_px: int = font_size()
	var height: int = line_height()
	var origin: Vector2 = Vector2(style.text_offset) if style != null else Vector2.ZERO
	origin.y += font.get_ascent(size_px) - _scroll_pixels
	if shadows and not channels:
		origin += Vector2(style.shadow_offset)
	for i: int in range(_page_start, mini(_index, _kinds.size())):
		if _kinds[i] != GLYPH or _lines[i] < _scrolled or _codes[i] == 32:
			continue
		var tint: Color = _shadows[i] if shadows else _colors[i]
		if tint.a <= 0.0:
			continue
		font.draw_char(canvas, origin + Vector2(_xs[i], (_lines[i] - _scrolled) * height), _codes[i], size_px, tint)
