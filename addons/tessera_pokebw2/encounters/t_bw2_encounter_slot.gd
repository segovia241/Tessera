@tool
class_name TBw2EncounterSlot
extends Resource
## One slot of a wild encounter table (B2W2's `WildEncSlot`): a species and the range its level is
## picked from. The slot's chance comes from its position in the table (`TBw2EncounterTable`).

## What `form` takes for a random form of the species each time (B2W2's `WILD_ENC_FORM_RANDOM`).
const FORM_RANDOM: int = 31

## Showdown species name ("Poochyena", "Basculin-Blue-Striped"). Empty: an empty slot.
@export var species: String = ""
## Lowest level.
@export_range(1, 100) var min_level: int = 1
## Highest level (a value below the lowest one gives the lowest one).
@export_range(1, 100) var max_level: int = 1
## B2W2's form number of the species (0 the base form, 31 a random form). Showdown names the form in
## `species` already; this only matters for random forms.
@export_range(0, 31) var form: int = 0


static func make(species_name: String, lowest: int, highest: int, form_number: int = 0) -> TBw2EncounterSlot:
	var slot: TBw2EncounterSlot = TBw2EncounterSlot.new()
	slot.species = species_name
	slot.min_level = lowest
	slot.max_level = highest
	slot.form = form_number
	return slot


func is_empty() -> bool:
	return species.is_empty()


func level_text() -> String:
	return str(min_level) if max_level <= min_level else "%d-%d" % [min_level, max_level]
