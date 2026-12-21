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
## A balloon of the sheet to show instead of `kind`'s (the first frame of its pair; -1: `kind`).
var balloon: int = -1
## The script names of the sheet's balloons (`emote ID, EMOTE_X`).
const SCRIPT_NAMES: Dictionary[String, int] = {
	"EMOTE_ELLIPSIS": ELLIPSIS, "EMOTE_MUSIC": NOTE, "EMOTE_SMILE": SMILE, "EMOTE_ANNOYED": ANNOYED,
	"EMOTE_EXCLAMATION": EXCLAIM, "EMOTE_HEART": HEART, "EMOTE_HAPPY": HAPPY, "EMOTE_ANGRY": ANGER,
	"EMOTE_QUESTION": QUESTION, "EMOTE_POISON": POISON, "EMOTE_WORRIED": WORRY, "EMOTE_SMALL_EXCLAMATION": SMALL_EXCLAIM,
}


static func register() -> void:
	for constant_name: String in SCRIPT_NAMES:
		TScript.register_constant(constant_name, SCRIPT_NAMES[constant_name])
	TScript.register("emote", emote_command)


## `emote ID, EMOTE_X`: a balloon over a character for a second; the script waits for it.
static func emote_command(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var node: TesseraActor = TScriptCommands.object_of(ctx, TScriptCommands.arg(a, 0, "0"))
	if node == null:
		return null
	var shown: TBw2WildEmote = show_balloon(node, TScript.value(TScriptCommands.arg(a, 1, str(EXCLAIM))))
	return func() -> bool: return not is_instance_valid(shown)


## Shows balloon `index` (any of the sheet's 23) over a character for `LIFE` seconds.
static func show_balloon(node: TesseraActor, index: int) -> TBw2WildEmote:
	var emote: TBw2WildEmote = make(Kind.NOTICE)
	emote.balloon = clampi(index, 0, SMALL_EXCLAIM)
	node.add_child(emote)
	emote.position = Vector2(0, -content_height(node.sheet) - 1.0)
	return emote


static var _heights: Dictionary[Texture2D, float] = {}


## How tall the drawing of a character sheet's first frame is, from its feet (its frames are drawn
## standing on the cell): the balloon goes just over it, whatever the frame's size.
static func content_height(sheet: Texture2D) -> float:
	if sheet == null:
		return 24.0
	if _heights.has(sheet):
		return _heights[sheet]
	var rows: int = TesseraActor.sheet_rows(sheet)
	@warning_ignore("integer_division")
	var frame: Vector2i = Vector2i(sheet.get_size()) / Vector2i(TesseraActor.SHEET_COLUMNS, rows)
	var image: Image = sheet.get_image()
	var height: float = float(frame.y) * 0.8
	if image != null:
		var used: Rect2i = image.get_region(Rect2i(Vector2i.ZERO, frame)).get_used_rect()
		if used.size.y > 0:
			height = float(frame.y - used.position.y)
	_heights[sheet] = height
	return height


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
	draw_balloon(self, _frame(), Vector2(0, _rise()))


func _frame() -> int:
	var step: float = SLEEP_FRAME_SECONDS if kind == Kind.SLEEP else FRAME_SECONDS
	var first: int = balloon if balloon >= 0 else FRAMES[kind]
	return first + (int(time / step) % 2 if first < SMALL_EXCLAIM else 0)


func _rise() -> float:
	return 0.0 if kind == Kind.SLEEP else -minf(time * 30.0, 3.0)


## What the balloon draws now, for a view that shows the map's characters itself (TMapView3D). The
## sparkle, drawn with lines, has no picture.
func view_picture() -> Dictionary:
	if kind == Kind.SPARKLE:
		return {}
	return {"texture": SHEET, "region": region(_frame()), "corner": Vector2(-CELL.x / 2.0, _rise() - CELL.y)}
