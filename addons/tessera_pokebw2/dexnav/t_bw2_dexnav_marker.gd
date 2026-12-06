class_name TBw2DexNavMarker
extends Node2D
## Where the DexNav's hidden Pokémon waits (`TBw2DexNavSearch`); the Pokémon itself is not drawn. On
## land the ground shakes with the cell's step effect (`TStepEffects`: the tall grass rustling), in
## bursts (`BURST_MS` shaking side to side, `REST_MS` still), or with leaves drawn shaking when the
## game has none for that ground. On water the cell's step effect
## (its ripples) loops, if the game has one, and bubbles rise.
@warning_ignore_start("integer_division")

const FRAME_MS: int = 110
const BURST_MS: int = 700
const REST_MS: int = 500
const SHAKE_MS: int = 70
## The sideways offsets of a burst, one every `SHAKE_MS`.
const SHAKE: Array[int] = [0, 1, 0, -1]
const LEAF: Color = Color(0.35, 0.75, 0.35)
const BUBBLE: Color = Color(0.93, 0.97, 1.0)
const BUBBLE_EDGE: Color = Color(0.3, 0.55, 0.8)
const BUBBLE_MS: int = 1100
## Each bubble: x in the cell, delay in milliseconds, radius.
const BUBBLES: Array[Vector3i] = [Vector3i(5, 0, 2), Vector3i(10, 400, 1), Vector3i(8, 750, 2)]
const BUBBLE_RISE: float = 10.0

var effect: TStepEffects.Effect = null
var water: bool = false
var tile: float = 16.0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var now: int = Time.get_ticks_msec()
	var bottom: Vector2 = Vector2(tile / 2.0, tile)
	var in_burst: int = now % (BURST_MS + REST_MS)
	var shaking: bool = water or in_burst < BURST_MS
	if effect != null and effect.texture != null:
		var frames: int = maxi(1, effect.frames)
		var frame: int = (now / FRAME_MS) % frames if shaking else frames - 1
		var size: Vector2 = Vector2(effect.frame_size)
		var shift: Vector2 = Vector2(SHAKE[(now / SHAKE_MS) % SHAKE.size()] if shaking and not water else 0, 0)
		draw_texture_rect_region(effect.texture, Rect2(bottom - Vector2(size.x / 2.0, size.y) + shift, size), Rect2(Vector2(frame * size.x, 0), size))
	elif not water:
		var shake: float = sin(now / 60.0) * 2.0
		for i: int in 3:
			var x: float = 3.0 + i * 5.0 + shake * (1 if i % 2 == 0 else -1)
			draw_line(Vector2(x, tile), Vector2(x + shake, tile - 8.0), LEAF, 2.0)
	if water:
		for bubble: Vector3i in BUBBLES:
			var phase: float = float((now + bubble.y) % BUBBLE_MS) / BUBBLE_MS
			var at: Vector2 = Vector2(bubble.x, roundf(tile - 3.0 - phase * BUBBLE_RISE))
			draw_circle(at, bubble.z + 1.0, BUBBLE_EDGE, true, -1.0, false)
			draw_circle(at, float(bubble.z), BUBBLE, true, -1.0, false)
