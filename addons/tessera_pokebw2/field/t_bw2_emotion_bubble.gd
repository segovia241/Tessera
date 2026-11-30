class_name TBw2EmotionBubble
extends Node2D
## Black 2 / White 2's emotion bubble over a field character (`fldeff_emotion_bubble.c`): "!", "?",
## a music note or "...". At the field's 30 frames a second it hops up and back down (it rises 6
## pixels, 2 less each frame, so 12 at its highest and back in 7 frames), stays `HOLD_FRAMES` and is done: it
## emits `finished` and goes away. A bubble plays its kind's sound as it shows ("!": SEQ_SE_FLD_07).
## The scene is the design: `bubble` (a Sprite2D whose bottom middle is the tail's tip, `HEIGHT` over
## the character's feet) and the texture and sound of each kind, in the order of `Kind`.

signal finished

enum Kind { EXCLAMATION, QUESTION, NOTE, ELLIPSIS }

const SCENE: String = "res://addons/tessera_pokebw2/field/emotion_bubble.tscn"
const RISE: float = 6.0
const FALL: float = 2.0
const HOLD_FRAMES: int = 30
## How high over the character's feet the bubble's tail rests (`FX32_CONST(22)` in
## `FldeffEmotionBubble_StepAnimation`): its tip on the top of the head.
const HEIGHT: float = 22.0
## B2W2's field runs at 30 frames a second: the bubble's frames are its frames (`HOLD_FRAMES` is a
## second, the hop about a quarter), as the real game shows them.
const FRAME: float = 1.0 / 30.0

@export var bubble: Sprite2D
@export var textures: Array[Texture2D] = []
@export var sounds: Array[AudioStream] = []

var kind: Kind = Kind.EXCLAMATION
var _height: float = 0.0
var _speed: float = RISE
var _held: int = -1
var _time: float = 0.0


## Shows a bubble of `p_kind` over `actor`'s head; await its `finished`.
static func show_over(actor: TesseraActor, p_kind: Kind) -> TBw2EmotionBubble:
	var made: TBw2EmotionBubble = (load(SCENE) as PackedScene).instantiate() as TBw2EmotionBubble
	made.kind = p_kind
	actor.add_child(made)
	made.position = Vector2(0.0, -HEIGHT)
	return made


func _ready() -> void:
	z_index = 4
	if bubble != null and int(kind) < textures.size():
		bubble.texture = textures[int(kind)]
	if int(kind) < sounds.size():
		TAudio.play_ui(sounds[int(kind)])


func _process(delta: float) -> void:
	_time += delta
	while _time >= FRAME:
		_time -= FRAME
		if _step():
			finished.emit()
			queue_free()
			return
	if bubble != null:
		bubble.position.y = -_height


## One frame; true when the bubble is done.
func _step() -> bool:
	if _held < 0:
		_height += _speed
		if _height > 0.0:
			_speed -= FALL
		else:
			_height = 0.0
			_held = 0
		return false
	_held += 1
	return _held >= HOLD_FRAMES
