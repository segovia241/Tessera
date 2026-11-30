class_name TBattleTrainerSprite
extends Node2D
## A trainer standing in the battle as Black 2 / White 2 draws it: its MCSS puppet, baked by
## tools/pokebw2/import_trainers.py into `frames.png` and `anim.json` (`TBw2TrainerClasses`).
## Sequence 0 is the trainer appearing (effect 0x237's McssPlayAnim) and 1 standing, in a loop; they
## play at 60 frames a second (`speed` scales them) with the feet on this node's position. The scene
## is the design: `sprite` draws the frames; the node's scale in the battle scene is its size.

signal sequence_finished

const APPEAR: int = 0
const STAND: int = 1

@export var sprite: Sprite2D

var speed: float = 1.0
## The node's scale in its scene (the trainer is drawn at x2 there), which its going shrinks from.
var base_scale: Vector2 = Vector2.ONE
var _rects: Array[Rect2] = []
var _offsets: Array[Vector2] = []
var _sequences: Array = []
var _sequence: int = -1
var _step: int = 0
var _ticks: float = 0.0


func _ready() -> void:
	base_scale = scale


## Loads the sprite of `folder` (`frames.png`, `anim.json`) and shows its first frame. False when
## there is none.
func setup(folder: String) -> bool:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("anim.json"))) if FileAccess.file_exists(folder.path_join("anim.json")) else null
	var texture: Texture2D = load(folder.path_join("frames.png")) as Texture2D if ResourceLoader.exists(folder.path_join("frames.png")) else null
	if not data is Dictionary or texture == null or sprite == null:
		return false
	_rects.clear()
	_offsets.clear()
	for frame: Variant in (data as Dictionary).get("frames", []):
		var rect: Array = (frame as Dictionary).get("rect", [0, 0, 0, 0])
		var offset: Array = (frame as Dictionary).get("offset", [0, 0])
		_rects.append(Rect2(float(rect[0]), float(rect[1]), float(rect[2]), float(rect[3])))
		_offsets.append(Vector2(float(offset[0]), float(offset[1])))
	_sequences = (data as Dictionary).get("sequences", [])
	sprite.texture = texture
	sprite.region_enabled = true
	sprite.centered = false
	_show(0)
	_sequence = -1
	set_process(false)
	return not _rects.is_empty()


## Plays `sequence`; `sequence_finished` comes at its end (a sequence that loops never ends).
func play(sequence: int) -> void:
	if sequence < 0 or sequence >= _sequences.size():
		sequence_finished.emit()
		return
	_sequence = sequence
	_step = 0
	_ticks = 0.0
	_show(int(_steps()[0][0]) if not _steps().is_empty() else 0)
	set_process(true)


func _steps() -> Array:
	return (_sequences[_sequence] as Dictionary).get("frames", []) if _sequence >= 0 and _sequence < _sequences.size() else []


func _process(delta: float) -> void:
	var steps: Array = _steps()
	if steps.is_empty():
		set_process(false)
		return
	_ticks += delta * 60.0 * maxf(speed, 0.0)
	while _ticks >= float(steps[_step][1]):
		_ticks -= float(steps[_step][1])
		_step += 1
		if _step >= steps.size():
			var sequence: Dictionary = _sequences[_sequence] as Dictionary
			if bool(sequence.get("loop", false)):
				_step = int(sequence.get("loop_start", 0))
			else:
				_step = steps.size() - 1
				_show(int(steps[_step][0]))
				set_process(false)
				sequence_finished.emit()
				return
		_show(int(steps[_step][0]))


func _show(frame: int) -> void:
	if sprite == null or frame < 0 or frame >= _rects.size():
		return
	sprite.region_rect = _rects[frame]
	sprite.position = _offsets[frame]
