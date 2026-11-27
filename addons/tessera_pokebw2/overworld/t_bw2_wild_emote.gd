class_name TBw2WildEmote
extends Node2D
## A balloon over a wild Pokémon on the map, from the emote sheet (`SHEET`: 23 balloons of 15 by 16,
## most in pairs that alternate): "!" when it notices the player, angry when it charges, "?" when it
## comes closer, worried when it runs away, "…" while it sleeps (loops until removed). The sparkle of
## a shiny Pokémon is drawn in code. A balloon rises a little and goes after `LIFE` seconds.

enum Kind { NOTICE, ANGRY, CURIOUS, WORRIED, SLEEP, SPARKLE }

const SHEET: Texture2D = preload("res://addons/tessera_pokebw2/art/emotes/emotes.png")
const CELL: Vector2i = Vector2i(15, 16)
## The sheet's balloons: first frame of each pair, and the lone small "!".
const ELLIPSIS: int = 0
const NOTE: int = 2
const SMILE: int = 4
const ANNOYED: int = 6
const EXCLAIM: int = 8
const HEART: int = 10
const HAPPY: int = 12
const ANGER: int = 14
const QUESTION: int = 16
const POISON: int = 18
const WORRY: int = 20
const SMALL_EXCLAIM: int = 22
const FRAMES: Dictionary[Kind, int] = {Kind.NOTICE: EXCLAIM, Kind.ANGRY: ANGER, Kind.CURIOUS: QUESTION, Kind.WORRIED: WORRY, Kind.SLEEP: ELLIPSIS}
const FRAME_SECONDS: float = 0.2
const SLEEP_FRAME_SECONDS: float = 0.6
const LIFE: float = 1.0
const SPARKLE_LIFE: float = 0.7
const SPARKLE: Color = Color(1.0, 0.95, 0.55)

var kind: Kind = Kind.NOTICE
var time: float = 0.0


static func make(p_kind: Kind) -> TBw2WildEmote:
	var emote: TBw2WildEmote = TBw2WildEmote.new()
	emote.kind = p_kind
	emote.z_index = 4
	emote.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return emote


## The region of balloon `index` (0..22) in `SHEET`.
static func region(index: int) -> Rect2:
	return Rect2(Vector2(index * CELL.x, 0), Vector2(CELL))


## Draws balloon `index` on `canvas` with its tail's tip at `tip`.
static func draw_balloon(canvas: CanvasItem, index: int, tip: Vector2) -> void:
	canvas.draw_texture_rect_region(SHEET, Rect2(tip - Vector2(CELL.x / 2.0, CELL.y), Vector2(CELL)), region(index))


func _process(delta: float) -> void:
	time += delta
	var life: float = SPARKLE_LIFE if kind == Kind.SPARKLE else LIFE
	if kind != Kind.SLEEP and time >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if kind == Kind.SPARKLE:
		var grow: float = time / SPARKLE_LIFE
		var color: Color = Color(SPARKLE, 1.0 - grow)
		for i: int in 5:
			var angle: float = i * TAU / 5.0 + grow * 1.5
			var point: Vector2 = Vector2(cos(angle), sin(angle)) * (5.0 + grow * 9.0)
			var arm: float = 3.0 * (1.0 - grow * 0.4)
			draw_line(point - Vector2(arm, 0), point + Vector2(arm, 0), color, 1.5)
			draw_line(point - Vector2(0, arm), point + Vector2(0, arm), color, 1.5)
			draw_circle(point, 1.2, Color(1, 1, 1, color.a))
		return
	var step: float = SLEEP_FRAME_SECONDS if kind == Kind.SLEEP else FRAME_SECONDS
	var frame: int = FRAMES[kind] + int(time / step) % 2
	var up: float = 0.0 if kind == Kind.SLEEP else -minf(time * 30.0, 3.0)
	draw_balloon(self, frame, Vector2(0, up))
