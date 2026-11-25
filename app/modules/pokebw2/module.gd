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
		"scenes": [{"name": "Villa Raíz", "scene": "res://maps/villa_raiz.tscn", "play": DEMO.path_join("maps/villa_raiz.tscn")},
			{"name": "Ruta 101", "scene": "res://maps/ruta_101.tscn", "play": DEMO.path_join("maps/ruta_101.tscn")}]}]
