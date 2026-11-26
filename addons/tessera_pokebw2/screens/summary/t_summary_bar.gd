class_name TSummaryBar
extends Control
## A bar of the summary: the HP left (green, yellow under half, red under a fifth) or the
## experience gained toward the next level. `fill` is resized inside `track`.

enum Source { HP, EXPERIENCE }

@export var source: Source = Source.HP
## The full length of the bar.
@export var track: Control
## Resized to the value.
@export var fill: ColorRect
@export var hp_colors: Dictionary[String, Color] = {"green": Color8(24, 197, 32), "yellow": Color8(238, 172, 0), "red": Color8(255, 74, 57)}
@export var experience_color: Color = Color8(64, 168, 248)

var ratio: float = 0.0


func show_pokemon(pokemon: TPokemon) -> void:
	if pokemon == null:
		return
	if source == Source.HP:
		ratio = clampf(float(pokemon.hp) / float(maxi(1, pokemon.max_hp())), 0.0, 1.0)
	else:
		ratio = pokemon.experience_progress()
	if fill == null or track == null:
		return
	var width: float = floorf(track.size.x * ratio)
	if ratio > 0.0:
		width = maxf(1.0, width)
	fill.size = Vector2(width, track.size.y)
	if source == Source.HP:
		fill.color = hp_colors.get("green" if ratio > 0.5 else ("yellow" if ratio > 0.2 else "red"), Color.GREEN)
	else:
		fill.color = experience_color
