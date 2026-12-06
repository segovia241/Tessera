class_name TBattleRoomEffect
extends TBattleFieldEffect
## Trick Room, Wonder Room and Magic Room as in Black 2 / White 2 (pokebw2's
## `res/battle/animations/moves/trick_room.s`, `wonder_room.s`, `magic_room.s`): everything fades
## to black, the stage is replaced by the room's background (`LoadBg`: screens 165, 195 and 198 of
## `btlv_effvm_bg`, 256 pixels wide), it fades back in, the room is held, and the same fades bring
## the stage back. Trick Room holds still for 50 frames; in the other two the background scrolls
## while the Pokémon shimmer and drift sideways. The room is drawn under the Pokémon, which stay
## in view the whole time: B2W2 hides them in Trick Room and blinks them in the other two
## (`hide_pokemon` and `flicker_alpha` 0 bring that back).
## Times are in 60ths of a second, as the scripts have them.

const FRAME: float = 1.0 / 60.0

@export var background: Texture2D
## Where the middle of the DS screen goes and how big a DS pixel is drawn.
@export var screen_center: Vector2 = Vector2(320.0, 180.0)
@export var pixel_scale: float = 2.5
## One `PaletteFade` to or from black: 16 levels, one every 2 frames.
@export var fade_frames: int = 32
@export var hold_frames: int = 50
## `BgMove`: how far the background scrolls up (DS pixels) and for how long.
@export var scroll_pixels: float = 0.0
@export var scroll_frames: int = 0
## Hides every Pokémon while the room shows (`McssSetVanish`, B2W2's Trick Room).
@export var hide_pokemon: bool = false
## `McssScale` blinking and `McssMoveXY`: the Pokémon shimmer for this many frames, every other
## frame at `flicker_alpha`, and drift sideways by this many stage pixels.
@export var flicker_frames: int = 0
@export_range(0.0, 1.0) var flicker_alpha: float = 0.55
@export var drift: float = 0.0
@export var drift_frames: int = 60
@export var sounds: Array[AudioStream] = []
@export var sound_volume_db: float = 0.0

var _black: float = 0.0
var _room: Node2D = null
var _background: CanvasItem = null
var _flicker_left: float = 0.0
var _flicker_on: bool = false
var _moved: Dictionary[TBattleSlot, Vector2] = {}


func _draw() -> void:
	if _black > 0.0:
		draw_rect(Rect2(screen_center - Vector2(4000.0, 4000.0), Vector2(8000.0, 8000.0)), Color(0.0, 0.0, 0.0, _black))


func _process(delta: float) -> void:
	if _flicker_left <= 0.0:
		return
	_flicker_left -= delta * speed
	_flicker_on = not _flicker_on
	var alpha: float = 1.0 if _flicker_on or _flicker_left <= 0.0 else flicker_alpha
	for slot: TBattleSlot in _moved:
		if is_instance_valid(slot):
			slot.modulate.a = alpha


func _exit_tree() -> void:
	_restore_pokemon()
	super._exit_tree()


func showing_room() -> bool:
	return _room != null and is_instance_valid(_room) and _room.is_visible_in_tree()


func blackness() -> float:
	return _black


func start() -> void:
	await _fade(1.0)
	_show_room()
	for sound: AudioStream in sounds:
		_play_sound(sound, sound_volume_db)
	await _fade(0.0)
	var hold: Tween = _tween()
	hold.set_parallel(true)
	hold.tween_interval(maxf(1.0, float(hold_frames)) * FRAME)
	var picture: Sprite2D = _background as Sprite2D
	if scroll_frames > 0 and picture != null:
		hold.tween_property(picture, "position:y", picture.position.y - scroll_pixels * pixel_scale, scroll_frames * FRAME)
	if not hide_pokemon:
		_flicker_left = flicker_frames * FRAME
		for slot: TBattleSlot in _moved:
			hold.tween_property(slot, "position:x", _moved[slot].x + drift, drift_frames * FRAME)
	await hold.finished
	await _fade(1.0)
	_flicker_left = 0.0
	if _room != null:
		_room.visible = false
	_restore_pokemon()
	await _fade(0.0)
	_room_over()


## The room is gone and the stage is back: it ends (a terrain may stay as a lasting light).
func _room_over() -> void:
	finished.emit()
	queue_free()


func _fade(to: float) -> void:
	var tween: Tween = _tween()
	tween.tween_method(_set_black, _black, to, maxf(1.0, float(fade_frames)) * FRAME)
	await tween.finished


func _set_black(value: float) -> void:
	_black = value
	queue_redraw()


func _show_room() -> void:
	_room = Node2D.new()
	_room.name = &"RoomBackground"
	_ground_layer(_room)
	_room.draw.connect(_draw_room_backdrop)
	_background = _make_background()
	if _background != null:
		_room.add_child(_background)
	for slot: TBattleSlot in _slots():
		_moved[slot] = slot.position
		if hide_pokemon:
			slot.visible = false


func _draw_room_backdrop() -> void:
	_room.draw_rect(Rect2(screen_center - Vector2(4000.0, 4000.0), Vector2(8000.0, 8000.0)), Color.BLACK)


## What replaces the stage: the room's picture, 256 DS pixels wide and centred on the screen.
func _make_background() -> CanvasItem:
	var picture: Sprite2D = Sprite2D.new()
	picture.texture = background
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.centered = false
	picture.scale = Vector2(pixel_scale, pixel_scale)
	var width: float = background.get_width() * pixel_scale if background != null else 0.0
	picture.position = Vector2(screen_center.x - width * 0.5, screen_center.y - 96.0 * pixel_scale)
	return picture


func _restore_pokemon() -> void:
	for slot: TBattleSlot in _moved:
		if is_instance_valid(slot):
			slot.visible = true
			slot.modulate.a = 1.0
			slot.position = _moved[slot]
	_moved.clear()
