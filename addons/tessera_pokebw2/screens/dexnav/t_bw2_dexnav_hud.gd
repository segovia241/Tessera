class_name TBw2DexNavHud
extends Control
## The small panel the DexNav leaves on the map while a search goes on: the species searched, its
## search level and the chain, and a line that tells how close and how careful to be. A species not
## caught yet shows as a silhouette (`unknown_icon_material` on the icon) named `unknown_name_key`.
## The design is the scene's; the script fills the nodes it is given and skips the ones left empty.

@export var picture: TPokemonPicture
@export var name_label: Label
@export var level_label: Label
@export var level_key: String = "BW2_DEXNAV_LEVEL"
@export var chain_label: Label
@export var chain_key: String = "BW2_DEXNAV_CHAIN"
@export var hint_label: Label
## The icon's material for a species not caught yet (a flat silhouette); none: its colours.
@export var unknown_icon_material: Material
## The name shown for a species not caught yet.
@export var unknown_name_key: String = "BW2_DEX_UNKNOWN_NAME"


func show_search(species_name: String, level: int, chain: int, hint_key: String, caught: bool = true) -> void:
	if picture != null:
		picture.show_species(species_name)
		if picture.icon_rect != null:
			picture.icon_rect.material = null if caught else unknown_icon_material
	if name_label != null:
		var species: BattleSpecies = BattleDex.get_species(species_name)
		if not caught:
			name_label.text = tr(unknown_name_key)
		else:
			name_label.text = species.name if species != null else species_name
	if level_label != null:
		level_label.text = tr(level_key).format({"level": level})
	if chain_label != null:
		chain_label.text = tr(chain_key).format({"chain": chain})
	if hint_label != null:
		hint_label.text = tr(hint_key)
