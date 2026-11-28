class_name TBw2McssSprite
extends Node2D
## A Nitro multi-cell sprite as B2W2 draws its people in demos (MCSS): the parts of `texture` (a 2D
## character sheet, 8-pixel tiles), the cells (`ncer`: OAMs), the cell animations (`nanr`: a cell per
## frame, with a translation, or rotation, scale and translation), the multi-cells (`nmcr`: nodes,
## each a cell animation at a position) and their animations (`nmar`), as exported to JSON by
## `tools/pokebw2/import_intro_art.py`. Every node runs its own cell animation from the time it was
## shown (the files' "continue" mode), at 60 frames a second; the first node and the first OAM are in
## front.
@warning_ignore_start("integer_division")

signal animation_finished

const TILE: int = 8
const FULL_TURN: float = 65536.0
const FX: float = 4096.0

@export var texture: Texture2D
@export_file("*.json") var data_path: String = ""

var data: Dictionary = {}
var animation: int = 0
var looping: bool = true
var ended: bool = false
var frame: int = 0
var _accumulator: float = 0.0
var _columns: int = 32


func _ready() -> void:
	if not data_path.is_empty() and FileAccess.file_exists(data_path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(data_path))
		if parsed is Dictionary:
			data = parsed
	if texture != null:
		_columns = maxi(1, texture.get_width() / TILE)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Plays multi-cell animation `index` from its start; `loop` false stops at its end
## (`animation_finished`).
func play(index: int, loop: bool = true) -> void:
	animation = index
	looping = loop
	ended = false
	frame = 0
	queue_redraw()


func _process(delta: float) -> void:
	_accumulator += delta
	var stepped: bool = false
	while _accumulator >= 1.0 / 60.0:
		_accumulator -= 1.0 / 60.0
		frame += 1
		stepped = true
	if stepped:
		if not looping and not ended and frame >= _length(_multi_sequence()):
			ended = true
			animation_finished.emit()
		queue_redraw()


func _multi_sequence() -> Dictionary:
	var sequences: Array = (data.get("nmar", {}) as Dictionary).get("sequences", [])
	return sequences[animation] if animation >= 0 and animation < sequences.size() else {}


static func _length(sequence: Dictionary) -> int:
	var total: int = 0
	for entry: Variant in sequence.get("frames", []):
		total += int((entry as Dictionary).get("duration", 1))
	return maxi(1, total)


## The frame of `sequence` at `at` frames: its content, looping when the sequence loops.
static func _content_at(sequence: Dictionary, at: int, loop: bool) -> Dictionary:
	var frames: Array = sequence.get("frames", [])
	if frames.is_empty():
		return {}
	var length: int = _length(sequence)
	var time: int = at
	if loop and str(sequence.get("play_mode", "")).contains("loop"):
		time = at % length
	elif time >= length:
		return (frames[frames.size() - 1] as Dictionary).get("content", {})
	var elapsed: int = 0
	for entry: Variant in frames:
		elapsed += int((entry as Dictionary).get("duration", 1))
		if time < elapsed:
			return (entry as Dictionary).get("content", {})
	return (frames[frames.size() - 1] as Dictionary).get("content", {})


func _draw() -> void:
	if texture == null or data.is_empty():
		return
	var multi: Dictionary = _content_at(_multi_sequence(), frame, looping)
	var cells: Array = (data.get("nmcr", {}) as Dictionary).get("multi_cells", [])
	var index: int = int(multi.get("index", 0))
	if index < 0 or index >= cells.size():
		return
	var nodes: Array = (cells[index] as Dictionary).get("nodes", [])
	var animations: Array = (data.get("nanr", {}) as Dictionary).get("sequences", [])
	for i: int in range(nodes.size() - 1, -1, -1):
		var node: Dictionary = nodes[i]
		var sequence_index: int = int(node.get("sequence", 0))
		if sequence_index < 0 or sequence_index >= animations.size():
			continue
		var content: Dictionary = _content_at(animations[sequence_index], frame, true)
		var origin: Vector2 = Vector2(float(node.get("x", 0)) + float(content.get("x", 0)), float(node.get("y", 0)) + float(content.get("y", 0)))
		var angle: float = -TAU * float(content.get("rotation", 0)) / FULL_TURN
		var scale_by: Vector2 = Vector2(float(content.get("scale_x", FX)) / FX, float(content.get("scale_y", FX)) / FX)
		_draw_cell(int(content.get("index", 0)), Transform2D(angle, scale_by, 0.0, origin))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_cell(cell_index: int, place: Transform2D) -> void:
	var cells: Array = (data.get("ncer", {}) as Dictionary).get("cells", [])
	if cell_index < 0 or cell_index >= cells.size():
		return
	var oams: Array = (cells[cell_index] as Dictionary).get("oams", [])
	draw_set_transform_matrix(place)
	for i: int in range(oams.size() - 1, -1, -1):
		var oam: Dictionary = oams[i]
		var size: Vector2 = Vector2(float(oam.get("width", 8)), float(oam.get("height", 8)))
		var at: Vector2 = Vector2(float(oam.get("x", 0)), float(oam.get("y", 0)))
		if bool(oam.get("double_size", false)):
			at += size / 2.0
		var character: int = int(oam.get("character", 0))
		var source: Rect2 = Rect2(Vector2((character % _columns) * TILE, (character / _columns) * TILE), size)
		var flip: Vector2 = Vector2(-1.0 if bool(oam.get("flip_h", false)) else 1.0, -1.0 if bool(oam.get("flip_v", false)) else 1.0)
		var rect: Rect2 = Rect2(at, size)
		if flip != Vector2.ONE:
			draw_set_transform_matrix(place * Transform2D(0.0, flip, 0.0, at + size / 2.0))
			rect = Rect2(-size / 2.0, size)
		draw_texture_rect_region(texture, rect, source)
		if flip != Vector2.ONE:
			draw_set_transform_matrix(place)
