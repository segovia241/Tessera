class_name TBw2WildEmote
extends Node2D
## A small mark over a wild Pokémon on the map, drawn in code: "!" in a balloon when it notices the
## player, a sweat drop when it runs away, "Z" when it sleeps (loops until removed), and the
## sparkle of a shiny one. It rises a little and goes after `LIFE` seconds (sleep stays).

enum Kind { NOTICE, SWEAT, SLEEP, SPARKLE }

const LIFE: float = 0.9
const SPARKLE_LIFE: float = 0.7
const BALLOON: Color = Color(1, 1, 1)
const OUTLINE: Color = Color(0.1, 0.1, 0.12)
const MARK: Color = Color(0.85, 0.1, 0.15)
const DROP: Color = Color(0.35, 0.65, 1.0)
const SPARKLE: Color = Color(1.0, 0.95, 0.55)

var kind: Kind = Kind.NOTICE
var time: float = 0.0


static func make(p_kind: Kind) -> TBw2WildEmote:
	var emote: TBw2WildEmote = TBw2WildEmote.new()
	emote.kind = p_kind
	emote.z_index = 4
	return emote


func _process(delta: float) -> void:
	time += delta
	var life: float = SPARKLE_LIFE if kind == Kind.SPARKLE else LIFE
	if kind != Kind.SLEEP and time >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	match kind:
		Kind.NOTICE:
			var up: float = -minf(time * 30.0, 4.0)
			draw_circle(Vector2(0, up), 6.5, OUTLINE)
			draw_circle(Vector2(0, up), 5.5, BALLOON)
			draw_rect(Rect2(-1, up - 4, 2, 5), MARK)
			draw_rect(Rect2(-1, up + 2, 2, 2), MARK)
		Kind.SWEAT:
			var fall: float = time * 10.0
			var at: Vector2 = Vector2(7, -2 + fall)
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4), at + Vector2(2.5, 0), at + Vector2(0, 2), at + Vector2(-2.5, 0)]), DROP)
		Kind.SLEEP:
			for i: int in 2:
				var phase: float = fmod(time + i * 0.8, 1.6) / 1.6
				var size: float = 4.0 + phase * 2.0
				var at: Vector2 = Vector2(4 + phase * 6.0, -phase * 10.0)
				var shape: PackedVector2Array = PackedVector2Array([at, at + Vector2(size, 0), at + Vector2(0, size), at + Vector2(size, size)])
				var fade: float = 1.0 - phase * phase
				draw_polyline(shape, Color(OUTLINE, fade), 3.0)
				draw_polyline(shape, Color(BALLOON, fade), 1.5)
		Kind.SPARKLE:
			var grow: float = time / SPARKLE_LIFE
			var color: Color = Color(SPARKLE, 1.0 - grow)
			for i: int in 5:
				var angle: float = i * TAU / 5.0 + grow * 1.5
				var point: Vector2 = Vector2(cos(angle), sin(angle)) * (5.0 + grow * 9.0)
				var arm: float = 3.0 * (1.0 - grow * 0.4)
				draw_line(point - Vector2(arm, 0), point + Vector2(arm, 0), color, 1.5)
				draw_line(point - Vector2(0, arm), point + Vector2(0, arm), color, 1.5)
				draw_circle(point, 1.2, Color(1, 1, 1, color.a))
