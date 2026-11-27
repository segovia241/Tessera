class_name TBw2WildRustle
extends Node2D
## Rustling grass with a "!" over it (Sword and Shield): in Mixed mode, where the random encounters of
## tall grass are. A hidden Pokémon (`pokemon`, made when the grass starts to rustle) waits in the
## cell; stepping into it starts its battle. It stops after `LIFE_TICKS`. The grass shakes with the
## tall grass step effect's frames when the game has one, else with drawn leaves.

const LIFE_TICKS: int = 60 * 7
const FRAME_MS: int = 110
const LEAF: Color = Color(0.35, 0.75, 0.35)
const BALLOON: Color = Color(1, 1, 1)
const OUTLINE: Color = Color(0.1, 0.1, 0.12)
const MARK: Color = Color(0.85, 0.1, 0.15)

var cell: Vector2i = Vector2i.ZERO
var pokemon: TPokemon = null
var kind: StringName = &""
var born_tick: int = 0
var effect: TStepEffects.Effect = null
var tile: float = 16.0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var now: int = Time.get_ticks_msec()
	var bottom: Vector2 = Vector2(tile / 2.0, tile)
	if effect != null and effect.texture != null:
		var frame: int = (now / FRAME_MS) % maxi(1, effect.frames)
		var size: Vector2 = Vector2(effect.frame_size)
		draw_texture_rect_region(effect.texture, Rect2(bottom - Vector2(size.x / 2.0, size.y), size), Rect2(Vector2(frame * size.x, 0), size))
	else:
		var shake: float = sin(now / 60.0) * 2.0
		for i: int in 3:
			var x: float = 3.0 + i * 5.0 + shake * (1 if i % 2 == 0 else -1)
			draw_line(Vector2(x, tile), Vector2(x + shake, tile - 8.0), LEAF, 2.0)
	var up: float = -4.0 + sin(now / 200.0)
	draw_circle(Vector2(tile / 2.0, up), 6.5, OUTLINE)
	draw_circle(Vector2(tile / 2.0, up), 5.5, BALLOON)
	draw_rect(Rect2(tile / 2.0 - 1, up - 4, 2, 5), MARK)
	draw_rect(Rect2(tile / 2.0 - 1, up + 2, 2, 2), MARK)
