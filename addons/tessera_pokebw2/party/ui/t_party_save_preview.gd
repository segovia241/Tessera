class_name TPartySavePreview
extends Control
## The party of a save as a row of pictures, for the title menu and the save screen
## (`TSavePreviews`). It reads the summary the party section stores next to its data, so nothing is
## loaded. One `picture_scene` is added to `row` per member.

## The picture of each member (a `TPokemonPicture`).
@export var picture_scene: PackedScene
## Where the pictures are added.
@export var row: Container
## Shown when the save has no Pokémon.
@export var empty_label: Label

var shown: Array[TPokemonPicture] = []


func show_save(slot_info: Dictionary) -> void:
	for picture: TPokemonPicture in shown:
		picture.queue_free()
	shown.clear()
	for member: Dictionary in members_of(slot_info):
		if picture_scene == null or row == null:
			break
		var picture: TPokemonPicture = picture_scene.instantiate() as TPokemonPicture
		if picture == null:
			break
		row.add_child(picture)
		picture.show_species(species_name_of(member), member.get("shiny", false) == true, member.get("female", false) == true)
		shown.append(picture)
	if empty_label != null:
		empty_label.visible = shown.is_empty()


## The species name (with its form) of a member entry, as the sprite provider takes it.
static func species_name_of(member: Dictionary) -> String:
	var form: String = str(member.get("form", ""))
	var base: String = str(member.get("species", ""))
	return base if form.is_empty() else base + "-" + form


## The member entries of the party summary in a `TSave.slot_info()` (empty when there is none).
static func members_of(slot_info: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var sections: Variant = slot_info.get("sections")
	if not sections is Dictionary:
		return result
	var summary: Variant = (sections as Dictionary).get(TPartySection.ID, (sections as Dictionary).get(String(TPartySection.ID)))
	if not summary is Dictionary:
		return result
	var members: Variant = (summary as Dictionary).get("members")
	if members is Array:
		for entry: Variant in members as Array:
			if entry is Dictionary and not str((entry as Dictionary).get("species", "")).is_empty():
				result.append(entry as Dictionary)
	return result
