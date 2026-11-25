extends TAppModule
## The Pokémon module: its project template (the Emerald tiles and characters and the maps made with them,
## on top of the base project) and its map demo. The demo is played inside Tessera from `DEMO`, a copy of
## the template's maps and tilesets made for Tessera's own paths (the assets are the template's).

const TEMPLATE_ID: StringName = &"pokebw2"
const DEMO: String = "res://app/modules/pokebw2/demo"


func _init() -> void:
	id = &"pokebw2"
	display_name = "Pokémon B2W2"
	description = "Pokémon fangames: Emerald tiles and characters, maps converted from pokeemerald."


func project_templates() -> Array[Dictionary]:
	return [{"id": TEMPLATE_ID, "name": "Pokémon B2W2", "description": description,
		"overlays": [["res://templates/pokebw2", "."], ["res://addons/tessera_pokebw2", "addons/tessera_pokebw2"]]}]


func demos() -> Array[Dictionary]:
	return [{"id": &"pokebw2_maps_2d", "name": "Emerald maps in 2D", "template": TEMPLATE_ID,
		"description": "Littleroot Town, Petalburg City and the two routes on either side of it, converted from pokeemerald with their 16x16 tiles: collisions, elevations, characters, signs and doors as in Emerald, and walking from Petalburg into each route without a fade.",
		"scenes": [_scene("Villa Raíz", "maps/littleroot_town.tscn"), _scene("Ciudad Petalia", "maps/petalburg_city.tscn"),
			_scene("Ruta 102", "maps/route_102.tscn"), _scene("Ruta 104", "maps/route_104.tscn")]}]


func _scene(scene_name: String, path: String) -> Dictionary:
	return {"name": scene_name, "scene": "res://" + path, "play": DEMO.path_join(path)}
