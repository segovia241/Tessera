class_name TBw2WaterRing
extends Node2D
## The ring of ripples around a wild Pokémon in the water (`TBw2WildActor`): a flat ellipse of whole
## pixels at the waterline that widens and fades, again and again.

const PERIOD_MS: float = 1400.0
const COLOUR: Color = Color(0.86, 0.95, 1.0, 0.7)
const HEIGHT_RATIO: float = 0.3

## Half the ellipse's width at its smallest, in pixels.
var radius: float = 8.0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var phase: float = fmod(Time.get_ticks_msec() / PERIOD_MS, 1.0)
	for ring: float in [phase, fmod(phase + 0.5, 1.0)]:
		var rx: float = radius * (1.0 + ring * 0.5)
		var colour: Color = COLOUR
		colour.a *= 1.0 - ring
		for point: Vector2i in ellipse(rx, maxf(1.0, rx * HEIGHT_RATIO)):
			draw_rect(Rect2(point, Vector2.ONE), colour)


## The pixels of an ellipse outline of half sizes `rx`, `ry` around (0, 0), each once.
static func ellipse(rx: float, ry: float) -> Array[Vector2i]:
	var seen: Dictionary[Vector2i, bool] = {}
	var steps: int = maxi(8, int(TAU * rx))
	for i: int in steps:
		var angle: float = TAU * float(i) / float(steps)
		seen[Vector2i(roundi(cos(angle) * rx), roundi(sin(angle) * ry))] = true
	var points: Array[Vector2i] = []
	points.assign(seen.keys())
	return points
