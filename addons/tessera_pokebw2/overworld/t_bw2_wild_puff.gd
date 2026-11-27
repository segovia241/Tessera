class_name TBw2WildPuff
extends Node2D
## The little cloud a wild Pokémon comes out of and goes away in (Let's Go's poof), drawn in code:
## a ring of soft puffs that spreads and fades in `LIFE` seconds.

const LIFE: float = 0.45
const PUFFS: int = 6
const COLOR: Color = Color(1, 1, 1, 0.9)

var time: float = 0.0


static func at(parent: Node, where: Vector2) -> TBw2WildPuff:
	var puff: TBw2WildPuff = TBw2WildPuff.new()
	puff.z_index = 3
	parent.add_child(puff)
	puff.global_position = where
	return puff


func _process(delta: float) -> void:
	time += delta
	if time >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var grow: float = time / LIFE
	var color: Color = Color(COLOR, COLOR.a * (1.0 - grow))
	for i: int in PUFFS:
		var angle: float = i * TAU / PUFFS
		var spot: Vector2 = Vector2(cos(angle), sin(angle) * 0.6) * (3.0 + grow * 9.0) + Vector2(0, -6)
		draw_circle(spot, 3.0 * (1.0 - grow * 0.5), color)
