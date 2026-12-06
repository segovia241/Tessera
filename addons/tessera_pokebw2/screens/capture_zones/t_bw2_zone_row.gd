class_name TBw2ZoneRow
extends Control
## One capture zone of the capture zones screen (`TBw2ZonesScreen`): its name, its state and the
## Pokémon of its encounter. Each state has its own look in the row's scene (`not_visited_mark`,
## `pending_mark`, `caught_mark`, `failed_mark`: the stripe, the state's plate and word); the one of
## the zone's state is shown, the others hidden.

## Every label that shows the zone's name (one per look, or one for all).
@export var zone_labels: Array[Label] = []
@export var not_visited_mark: CanvasItem
@export var pending_mark: CanvasItem
@export var caught_mark: CanvasItem
@export var failed_mark: CanvasItem
## The Pokémon of the zone's encounter, hidden when there is none.
@export var picture: TPokemonPicture
@export var species_label: Label


func show_zone(zone_name: String, state: StringName, species: String) -> void:
	for label: Label in zone_labels:
		if label != null:
			label.text = zone_name
	var marks: Dictionary[StringName, CanvasItem] = {
		TBw2CaptureZones.STATUS_NOT_VISITED: not_visited_mark, TBw2CaptureZones.STATUS_PENDING: pending_mark,
		TBw2CaptureZones.STATUS_CAUGHT: caught_mark, TBw2CaptureZones.STATUS_FAILED: failed_mark,
	}
	for key: StringName in marks:
		if marks[key] != null:
			marks[key].visible = key == state
	if picture != null:
		picture.visible = not species.is_empty()
		if species.is_empty():
			picture.clear()
		else:
			picture.show_species(species)
	if species_label != null:
		species_label.text = species
