class_name TSummaryTypes
extends Control
## The types of the Pokémon as badges, one `badge_scene` per type added to `row`.

enum Source { TYPES, TERA_TYPE }

## The species' types, or the Pokémon's Tera type.
@export var source: Source = Source.TYPES
## One badge (a `TPokemonBadge`).
@export var badge_scene: PackedScene
@export var row: Container

var badges: Array[TPokemonBadge] = []


func show_pokemon(pokemon: TPokemon) -> void:
	for badge: TPokemonBadge in badges:
		if badge.get_parent() != null:
			badge.get_parent().remove_child(badge)
		badge.queue_free()
	badges.clear()
	if pokemon == null or badge_scene == null or row == null:
		return
	var names: PackedStringArray = pokemon.types()
	if source == Source.TERA_TYPE:
		names = PackedStringArray([pokemon.tera_type if not pokemon.tera_type.is_empty() else (names[0] if not names.is_empty() else "")])
	for type_name: String in names:
		if type_name.is_empty():
			continue
		var badge: TPokemonBadge = badge_scene.instantiate() as TPokemonBadge
		if badge == null:
			break
		row.add_child(badge)
		badge.show_type(type_name)
		badges.append(badge)


func shown_types() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for badge: TPokemonBadge in badges:
		result.append(badge.key)
	return result
