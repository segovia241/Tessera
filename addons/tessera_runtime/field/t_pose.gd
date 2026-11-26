class_name TPose
extends Resource
## A field pose of a character: frames of a pose sheet played once, holding the last one until the
## pose ends ([TFieldPose]). The sheet is `sheet`, or the PNG named like the character's sheet plus
## `suffix` next to it (`nate.png` and `_field_move` give `nate_field_move.png`).

## Sheet of the pose. Empty: the one beside the character's sheet with `suffix`.
@export var sheet: Texture2D
## Suffix of the sheet beside the character's sheet.
@export var suffix: String = ""
## Size of one frame. Zero: square frames as tall as the sheet (a strip).
@export var frame_size: Vector2i = Vector2i.ZERO
## Frames in the order they play.
@export var frames: PackedInt32Array = PackedInt32Array()
## Ticks (60 per second) each frame of `frames` stays.
@export var ticks: PackedInt32Array = PackedInt32Array()
## Pixels the character is lifted while each frame of `frames` shows (empty or missing: 0).
@export var lifts: PackedInt32Array = PackedInt32Array()


## Ticks until the last frame shows and the pose holds.
func total_ticks() -> int:
	var total: int = 0
	for i: int in frames.size():
		total += ticks[i] if i < ticks.size() else 1
	return total


func ticks_at(index: int) -> int:
	return maxi(ticks[index] if index < ticks.size() else 1, 1)


func lift_at(index: int) -> int:
	return lifts[index] if index < lifts.size() else 0
