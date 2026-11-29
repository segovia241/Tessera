class_name TSpeciesSheet
extends RefCounted
## One species image and how it plays, a typed port of NoomEngine's `SpeciesSprites.sheet_info`.
##
## An animated sheet is a grid of equal cells read left to right, top to bottom. With the B2W2
## `front.json` / `back.json` next to it (shared by `front_shiny.png`, `front_female.png`...), the
## cells are `frame_size`, `columns` per row, and `sequences[0].frames` is the B2W2 timeline:
## `[frame, ticks]` at `fps` (60) ticks per second, looping from `loop_start`. Without it, cells are
## `default_frame_size` squares shown one every `frame_time` seconds; an image that cannot be split
## that way is one frame. The image is scanned once: which cells hold something (`frames`) and the
## union of their used pixels (`used`), whose bottom center is where the feet go.
## A still sheet (any other texture) is one frame whose feet are its bottom center.
@warning_ignore_start("integer_division")

const DEFAULT_FRAME_SIZE: int = 160
const DEFAULT_FRAME_TIME: float = 0.12
## Animated sheets are DS pixels, shown at x2 (a whole number, so every pixel stays square), like the
## battle's HP boxes.
const ANIMATED_SCALE: float = 2.0

var texture: Texture2D = null
var animated: bool = false
var hframes: int = 1
var vframes: int = 1
var frames: int = 1
var frame_size: Vector2i = Vector2i.ZERO
var used: Rect2i = Rect2i()
var origin: Vector2i = Vector2i.ZERO
var has_origin: bool = false
var display_scale: float = 1.0
var frame_time: float = DEFAULT_FRAME_TIME
var fps: float = 60.0
var loop: bool = true
var loop_start: int = 0
## The row under the lowest drawn pixel of each cell: where that frame's feet are.
var frame_bottoms: PackedInt32Array = PackedInt32Array()
## Set by hand in the timeline file (the app's species screen writes `"float"`): `"float"` lifts
## the Pokémon that many sheet pixels off the ground, or sinks it when negative (0 by default:
## every frame stands on it), and `"feet_row"` fixes the feet at one row for
## the whole animation (for one that hops, which would otherwise never leave the ground).
var lift: int = 0
var feet_row: int = -1
var timeline_frames: PackedInt32Array = PackedInt32Array()
var timeline_ticks: PackedInt32Array = PackedInt32Array()

var _total_ticks: int = 0
var _loop_start_ticks: int = 0


static func still(value: Texture2D) -> TSpeciesSheet:
	var sheet: TSpeciesSheet = TSpeciesSheet.new()
	sheet.texture = value
	if value != null:
		sheet.frame_size = Vector2i(value.get_width(), value.get_height())
		sheet.used = Rect2i(Vector2i.ZERO, sheet.frame_size)
	return sheet


## `meta` is the parsed side `.json` (empty when the sheet has none).
static func from_animated(value: Texture2D, meta: Dictionary, default_frame_size: int = DEFAULT_FRAME_SIZE) -> TSpeciesSheet:
	var sheet: TSpeciesSheet = TSpeciesSheet.still(value)
	if value == null:
		return sheet
	sheet.animated = true
	sheet.display_scale = ANIMATED_SCALE
	var width: int = value.get_width()
	var height: int = value.get_height()
	var side: int = maxi(1, default_frame_size)
	var columns: int = width / side
	var rows: int = height / side
	if width % side != 0 or height % side != 0 or columns < 1 or rows < 1:
		side = mini(width, height)
		columns = 1
		rows = 1
	var cell: Vector2i = Vector2i(side, side)
	sheet.lift = int(meta.get("float", 0))
	sheet.feet_row = int(meta.get("feet_row", -1))
	if meta.has("frame_size"):
		var size_value: Array = meta.get("frame_size", [side, side]) as Array
		cell = Vector2i(int(size_value[0]), int(size_value[1]))
		columns = maxi(1, int(meta.get("columns", 1)))
		rows = maxi(1, ceili(float(meta.get("frame_count", 1)) / float(columns)))
		var origin_value: Array = meta.get("origin", []) as Array
		if origin_value.size() == 2:
			sheet.origin = Vector2i(int(origin_value[0]), int(origin_value[1]))
			sheet.has_origin = true
		var sequences: Array = meta.get("sequences", []) as Array
		if not sequences.is_empty():
			var sequence: Dictionary = sequences[0] as Dictionary
			for entry: Variant in sequence.get("frames", []) as Array:
				var pair: Array = entry as Array
				sheet.timeline_frames.append(int(pair[0]))
				sheet.timeline_ticks.append(int(pair[1]))
			sheet.loop = bool(sequence.get("loop", true))
			sheet.loop_start = int(sequence.get("loop_start", 0))
			sheet.fps = float(meta.get("fps", 60))
	sheet.hframes = columns
	sheet.vframes = rows
	sheet.frame_size = cell
	sheet._scan(value)
	sheet._prepare_timeline()
	return sheet


func has_timeline() -> bool:
	return not timeline_frames.is_empty()


## The frame shown `seconds` after the start: the B2W2 timeline (looping from `loop_start`), or one
## frame every `frame_time` without one. Same result as NoomEngine's `SpeciesSprites.frame_at`.
func frame_at(seconds: float) -> int:
	if frames <= 1:
		return 0
	if timeline_frames.is_empty():
		return int(seconds / maxf(0.001, frame_time)) % frames
	var tick: int = int(seconds * fps + 0.0001)
	if _total_ticks <= 0:
		return timeline_frames[0]
	if tick >= _total_ticks:
		if not loop:
			return timeline_frames[timeline_frames.size() - 1]
		var span: int = _total_ticks - _loop_start_ticks
		tick = _loop_start_ticks + (tick - _loop_start_ticks) % span if span > 0 else _total_ticks - 1
	for i: int in timeline_ticks.size():
		tick -= timeline_ticks[i]
		if tick < 0:
			return timeline_frames[i]
	return timeline_frames[timeline_frames.size() - 1]


## Seconds of one loop of the animation.
func cycle_time() -> float:
	if timeline_frames.is_empty():
		return float(frames) * frame_time
	return float(_total_ticks) / fps


## The cell of frame `index` in the texture, in pixels.
func frame_rect(index: int) -> Rect2:
	return Rect2(float((index % hframes) * frame_size.x), float((index / hframes) * frame_size.y), float(frame_size.x), float(frame_size.y))


## The ground point inside a cell: the B2W2 MCSS origin, else the bottom center of what is used.
func ground_point() -> Vector2:
	if has_origin:
		return Vector2(origin)
	return Vector2(float(used.position.x) + float(used.size.x) / 2.0, float(used.position.y + used.size.y))


## The `Sprite2D.offset` (not centered) that puts the feet on the node origin: for animated sheets
## the horizontal center of the used box and the lowest drawn pixel of `frame` (so no frame floats),
## or `feet_row` when the timeline fixes it, raised by `lift`; the bottom center of the image for
## still ones.
func feet_offset(frame: int = 0) -> Vector2:
	if animated:
		var bottom: int = used.position.y + used.size.y
		if feet_row >= 0:
			bottom = feet_row
		elif frame >= 0 and frame < frame_bottoms.size() and frame_bottoms[frame] > 0:
			bottom = frame_bottoms[frame]
		return Vector2(-(float(used.position.x) + float(used.size.x) / 2.0), -float(bottom + lift))
	return Vector2(-float(frame_size.x) / 2.0, -float(frame_size.y))


func _scan(value: Texture2D) -> void:
	var image: Image = value.get_image()
	if image == null:
		return
	if image.is_compressed():
		image.decompress()
	var union: Rect2i = Rect2i()
	var last: int = 0
	frame_bottoms.resize(hframes * vframes)
	frame_bottoms.fill(0)
	for i: int in hframes * vframes:
		var cell: Rect2i = Rect2i((i % hframes) * frame_size.x, (i / hframes) * frame_size.y, frame_size.x, frame_size.y)
		var inside: Rect2i = cell.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
		if inside.size.x <= 0 or inside.size.y <= 0:
			continue
		var part: Rect2i = image.get_region(inside).get_used_rect()
		if part.size.x > 0:
			last = i
			part.position += inside.position - cell.position
			frame_bottoms[i] = part.position.y + part.size.y
			union = part if union.size.x == 0 else union.merge(part)
	frames = last + 1
	if union.size.x > 0:
		used = union


func _prepare_timeline() -> void:
	_total_ticks = 0
	for ticks: int in timeline_ticks:
		_total_ticks += ticks
	_loop_start_ticks = 0
	for i: int in mini(loop_start, timeline_ticks.size()):
		_loop_start_ticks += timeline_ticks[i]
