class_name TCharacterPicture
extends Control
## A character drawn from its sheet (the layout of `TesseraActor`: square frames, 3 columns, 4 or 8
## rows) facing `direction` and, with `walking`, walking in place: step A, standing, step B,
## standing, `step_time` seconds each, as on the map. Used by the text entry to show who is being
## named.

@export var sheet: Texture2D:
	set(value):
		sheet = value
		_refresh()
## A `TDir` direction (down by default).
@export var direction: int = TDir.DOWN
@export var walking: bool = true
@export var step_time: float = 0.2
## The frame is drawn at this many screen pixels per sheet pixel.
@export var pixel_scale: float = 2.0
@export var sprite: Sprite2D

var _time: float = 0.0
var _step: int = 0

const WALK_COLUMNS: PackedInt32Array = [1, 0, 2, 0]


func _ready() -> void:
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(sprite, false, Node.INTERNAL_MODE_FRONT)
	resized.connect(_place)
	_refresh()


func _process(delta: float) -> void:
	if not walking or sheet == null:
		return
	_time += delta
	if _time >= step_time:
		_time -= step_time
		_step = (_step + 1) % WALK_COLUMNS.size()
		_apply_frame()


func shown_frame() -> int:
	return sprite.frame if sprite != null else -1


func _refresh() -> void:
	if sprite == null:
		return
	sprite.texture = sheet
	if sheet == null:
		return
	sprite.hframes = TesseraActor.SHEET_COLUMNS
	sprite.vframes = TesseraActor.sheet_rows(sheet)
	sprite.scale = Vector2(pixel_scale, pixel_scale)
	_step = 0
	_apply_frame()
	_place()


func _apply_frame() -> void:
	var row: int = clampi(direction - 1, 0, 3)
	var column: int = WALK_COLUMNS[_step] if walking else 0
	sprite.frame = row * TesseraActor.SHEET_COLUMNS + column


func _place() -> void:
	if sprite != null:
		sprite.position = size * 0.5
