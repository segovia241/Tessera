class_name TPlaceNamePopup
extends Control
## The banner that shows a place name when the player arrives, as the root of a scene designed at
## 640x360 (the scene is the design: the script reaches its nodes only through the exported
## properties). The timing is Black 2 / White 2's (`src/ov036/field_place_name.c`): frames at
## [member frames_per_second], a pause to prepare, the band slides in (60 % straight, then 40 % half
## a sine of [member band_swing] pixels), waits, slides out to [member band_to] and stays hidden a few
## frames. A new name while one shows interrupts it: the shown one slides out from where it is,
## then the new one comes in. Subclasses add bands with [method _make_bands] and fill them in
## [method _fill]; a module can ship its own banner this way (two bands, a season icon).
@warning_ignore_start("integer_division")

signal finished

enum Mode { REST, PREPARE, ENTER, WAIT, LAUNCH, LAND, HIDDEN }

## Shows the name.
@export var name_label: Label
## Shows the place icon. Optional.
@export var icon_rect: TextureRect
## Icon used when the map has none. Empty: no icon.
@export var default_icon: Texture2D
## The part that slides in and out.
@export var band: Control
## A part inside the band that stays still while the band moves (a background seen through it). Optional.
@export var band_plate: Control

@export_group("Timing")
## Frames per second of every count below (B2W2's field runs at 30).
@export var frames_per_second: float = 30.0
## From the request until the band starts to come in.
@export var frames_prepare: int = 14
## Coming in.
@export var frames_in: int = 10
## Still, until the counter passes this.
@export var frames_wait: int = 30
## Going out.
@export var frames_out: int = 12
## Gone, until it rests again.
@export var frames_hidden: int = 5

@export_group("Motion")
## Offset, in pixels of the band's parent, the band comes in from.
@export var band_from: int = -32
## Height of the half sine after the straight part.
@export var band_swing: int = -3
## Offset the band leaves to.
@export var band_to: int = -64

## Advance with the frame time. Off: call [method step] (tests).
var auto_advance: bool = true
var mode: Mode = Mode.REST
## Frames in the current mode (B2W2 raises it at the start of each frame, 0 when the mode changes).
var counter: int = 0
## The last name asked for.
var last_text: String = ""
var bands: Array[Band] = []

var _mode_step: int = 0
var _request: Dictionary = {}
var _current: Dictionary = {}
var _elapsed: float = 0.0
var _homes: Dictionary[Control, Vector2] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bands = _make_bands()
	for b: Band in bands:
		for node: Control in [b.node, b.plate]:
			if node != null:
				_homes[node] = node.position
	if name_label != null:
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_layout()


func _process(delta: float) -> void:
	if not auto_advance:
		return
	if mode == Mode.REST and _request.is_empty():
		_elapsed = 0.0
		return
	_elapsed += delta * frames_per_second
	var n: int = 0
	while _elapsed >= 1.0 and n < 4:
		_elapsed -= 1.0
		n += 1
		step()
	_elapsed = minf(_elapsed, 1.0)


## Shows `text` with `icon` (null: [member default_icon]). `info` carries what a subclass needs (the
## season of the B2W2 banner). A banner already showing leaves first.
func show_place(text: String, icon: Texture2D = null, info: Dictionary = {}) -> void:
	last_text = text
	_interrupt()
	_request = {"text": text, "icon": icon if icon != null else default_icon, "info": info}


func is_showing() -> bool:
	return mode != Mode.REST or not _request.is_empty()


## Hides it at once, without animation.
func hide_now() -> void:
	_request = {}
	_set_mode(Mode.REST)
	for b: Band in bands:
		b.update()
	_layout()


## One banner frame (`PlaceName_Main`): raise the counter, run the mode, move the bands.
func step() -> void:
	counter += 1
	match mode:
		Mode.REST:
			if not _request.is_empty():
				_set_mode(Mode.PREPARE)
		Mode.PREPARE:
			if counter == 1:
				_current = _request
				_request = {}
				if String(_current.get("text", "")).is_empty():
					_set_mode(Mode.REST)
			if mode == Mode.PREPARE and counter >= maxi(1, frames_prepare):
				_fill(String(_current.get("text", "")), _current.get("icon") as Texture2D, _current.get("info", {}) as Dictionary)
				_set_mode(Mode.ENTER)
		Mode.ENTER:
			if _mode_step == 0:
				for b: Band in bands:
					b.slide_in(counter, frames_in)
				_mode_step = 1
			elif counter > frames_in and _all_still():
				_set_mode(Mode.WAIT)
		Mode.WAIT:
			if counter > frames_wait:
				_set_mode(Mode.LAUNCH)
		Mode.LAUNCH:
			if _mode_step == 0:
				_mode_step = 1
			else:
				_set_mode(Mode.LAND)
		Mode.LAND:
			if _mode_step == 0:
				for b: Band in bands:
					b.slide_out(0, frames_out)
				_mode_step = 1
			elif counter > frames_out and _all_still():
				_set_mode(Mode.HIDDEN)
		Mode.HIDDEN:
			if counter > frames_hidden:
				_set_mode(Mode.REST)
				finished.emit()
	for b: Band in bands:
		b.update()
	_layout()


## The bands this banner moves. The default is one, [member band] with [member band_plate].
func _make_bands() -> Array[Band]:
	var out: Array[Band] = []
	if band != null:
		out.append(Band.new(band, band_plate, band_from, band_swing, band_to))
	return out


## Puts the name, the icon and anything else of the request on the nodes, before they come in.
func _fill(text: String, icon: Texture2D, _info: Dictionary) -> void:
	if name_label != null:
		name_label.text = text
	if icon_rect != null:
		icon_rect.texture = icon
		icon_rect.visible = icon != null


func _interrupt() -> void:
	var next: Mode = Mode.REST
	var t: int = 0
	match mode:
		Mode.REST, Mode.HIDDEN:
			return
		Mode.WAIT, Mode.LAUNCH, Mode.LAND:
			next = Mode.LAND
		Mode.ENTER:
			next = Mode.LAND
			t = int(float(frames_out) * (1.0 - float(counter) / float(maxi(1, frames_in))))
		Mode.PREPARE:
			next = Mode.REST
	_set_mode(next)
	counter = t


func _set_mode(m: Mode) -> void:
	mode = m
	counter = 0
	_mode_step = 0
	if m == Mode.REST:
		for b: Band in bands:
			b.hide()


func _all_still() -> bool:
	for b: Band in bands:
		if b.changed:
			return false
	return true


func _layout() -> void:
	for b: Band in bands:
		if b.node != null:
			b.node.visible = b.visible
			b.node.position = _homes.get(b.node, Vector2.ZERO) + Vector2(0, b.y)
		if b.plate != null:
			b.plate.position = _homes.get(b.plate, Vector2.ZERO) - Vector2(0, b.y)


## The DS sine (`FX_SinIdx`): an angle of 0..0xffff through a 4096-entry table, in 4.12 fixed point.
static func ds_sin(index: int) -> int:
	return roundi(sin(float((index & 0xffff) >> 4) * TAU / 4096.0) * 4096.0)


static func c_div(a: int, b: int) -> int:
	if b == 0:
		return 0
	var q: int = absi(a) / absi(b)
	return q if (a >= 0) == (b > 0) else -q


## One band (`PlaceNameLetter`): its state and its vertical offset, in integers as in B2W2.
class Band:
	extends RefCounted
	enum State { NONE, SLIDE_IN, SLIDE_OUT, HIDE }

	var node: Control
	var plate: Control
	var from: int = 0
	var swing: int = 0
	var to: int = 0
	var state: State = State.NONE
	var phase: int = 0
	var changed: bool = false
	var visible: bool = false
	var y: int = 0
	var _start: int = 0
	var _frames: int = 0
	var _stage: int = 0
	var _done: bool = false
	var _m_frame: int = 0
	var _m_y: int = 0
	var _m_y0: int = 0
	var _m_y1: int = 0
	var _m_total: int = 0
	var _s_frame: int = 0
	var _s_total: int = 0
	var _s_sin: int = 0

	func _init(p_node: Control, p_plate: Control, p_from: int, p_swing: int, p_to: int) -> void:
		node = p_node
		plate = p_plate
		from = p_from
		swing = p_swing
		to = p_to

	func slide_in(start: int, frames: int) -> void:
		_start = start
		_frames = frames
		_set_state(State.SLIDE_IN)

	func slide_out(start: int, frames: int) -> void:
		_start = start
		_frames = frames
		_set_state(State.SLIDE_OUT)

	func hide() -> void:
		_set_state(State.HIDE)

	func _set_state(s: State) -> void:
		if state != s:
			state = s
			phase = 0
			changed = true

	func update() -> void:
		if not changed:
			return
		match state:
			State.SLIDE_IN:
				changed = _slide_in()
			State.SLIDE_OUT:
				changed = _slide_out()
			State.HIDE:
				visible = false
				changed = false
			_:
				changed = false

	func _slide_in() -> bool:
		match phase:
			0:
				_stage = 0
				_done = false
				_move_from(from, 0, _start, int(_frames * 0.6))
				_s_total = int(_frames * 0.4)
				visible = true
				phase = 1
			1:
				_animate()
				if _done:
					phase = 2
			_:
				return false
		y = _m_y if _stage == 0 else (swing * _s_sin) >> 12
		return true

	func _slide_out() -> bool:
		match phase:
			0:
				_move_from(y, to, _start, _frames)
				phase = 1
			1:
				_move()
				if _m_frame > _m_total:
					visible = false
					phase = 2
			_:
				return false
		y = _m_y
		return true

	func _move_from(y0: int, y1: int, frame: int, total: int) -> void:
		_m_frame = frame
		_m_y = y0
		_m_y0 = y0
		_m_y1 = y1
		_m_total = total

	func _move() -> void:
		var f: int = _m_frame
		_m_frame += 1
		if f < _m_total:
			_m_y = _m_y0 + TPlaceNamePopup.c_div((_m_y1 - _m_y0) * _m_frame, _m_total)
		else:
			_m_y = _m_y1

	func _animate() -> void:
		match _stage:
			0:
				_move()
				if _m_frame > _m_total:
					_s_frame = 0
					_s_sin = 0
					_stage = 1
			1:
				var f: int = _s_frame
				_s_frame += 1
				if f < _s_total:
					_s_sin = TPlaceNamePopup.ds_sin(TPlaceNamePopup.c_div(0x7fff * _s_frame, _s_total))
				else:
					_s_sin = TPlaceNamePopup.ds_sin(0x7fff)
				if _s_frame > _s_total:
					_stage = 2
			_:
				_done = true
