extends TAppModule
## The Pokémon Black 2 / White 2 module: its project template (the B2W2 assets, tilesets and maps on top
## of the base project) and its 3D map demo.

const TEMPLATE_ID: StringName = &"pokebw2"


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
		"scenes": [{"name": "Villa Raíz", "scene": "res://maps/villa_raiz.tscn"},
			{"name": "Ruta 101", "scene": "res://maps/ruta_101.tscn"}]}]
