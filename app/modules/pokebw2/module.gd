extends TAppModule
## The Pokémon Black 2 / White 2 module: its project template (the B2W2 assets, tilesets and maps on top
## of the base project) and its 3D map demo. The demo is played inside Tessera from `DEMO`, a copy of
## the template's maps and tile library made for Tessera's own paths (the assets are the template's).

const TEMPLATE_ID: StringName = &"pokebw2"
const DEMO: String = "res://app/modules/pokebw2/demo"


func _init() -> void:
	id = &"pokebw2"
	display_name = "Pokémon B2W2"
	description = "Black 2 / White 2 style: 3D tile maps, B2W2 assets and behaviors."


func project_templates() -> Array[Dictionary]:
	return [{"id": TEMPLATE_ID, "name": "Pokémon B2W2", "description": description,
		"overlays": [["res://templates/pokebw2", "."], ["res://addons/tessera_pokebw2", "addons/tessera_pokebw2"]]}]


func demos() -> Array[Dictionary]:
	return [{"id": &"pokebw2_maps_3d", "name": "B2W2 3D maps", "template": TEMPLATE_ID,
		"description": "Walk around two GridMap maps in the Black 2 / White 2 style: movement, collisions, steps, a slope and ponds.",
		"scenes": [_scene("Villa Raíz", "maps/villa_raiz.tscn"), _scene("Ruta 101", "maps/ruta_101.tscn")]},
		{"id": &"pokebw2_maps_2d_to_3d", "name": "From 2D to 3D", "template": TEMPLATE_ID,
		"description": "Littleroot Town made in 2D with the Emerald tiles, and the same map turned into 3D with its characters, signs, doors and collisions. Both lead north to Ruta 101 in 3D and back.",
		"scenes": [_scene("Villa Raíz 2D", "maps/villa_raiz_2d.tscn"), _scene("Villa Raíz 3D (from 2D)", "maps/villa_raiz_from_2d.tscn")]}]


func _scene(scene_name: String, path: String) -> Dictionary:
	return {"name": scene_name, "scene": "res://" + path, "play": DEMO.path_join(path)}
