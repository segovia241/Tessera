class_name TBw2PokedexSavePreview
extends Control
## How many species a save's Pokédex has seen and caught, before it is loaded (`TSavePreviews`), as
## the title menu of Black 2 / White 2 shows it beside Continue. It reads the summary
## `{"seen": int, "caught": int}` of the save section `SECTION_ID`; the Pokédex does not record them
## yet (docs/dev/POKEBW2_ROADMAP.md, M2-21), so until it does the preview stays hidden.

const SECTION_ID: StringName = &"pokebw2.pokedex"
const SUMMARY_SEEN: String = "seen"
const SUMMARY_CAUGHT: String = "caught"

## Shows the species seen.
@export var seen_label: Label
## Shows the species caught.
@export var caught_label: Label


func show_save(slot_info: Dictionary) -> void:
	var summary: Dictionary = summary_of(slot_info)
	visible = summary.has(SUMMARY_SEEN) or summary.has(SUMMARY_CAUGHT)
	if seen_label != null:
		seen_label.text = str(int(summary.get(SUMMARY_SEEN, 0)))
	if caught_label != null:
		caught_label.text = str(int(summary.get(SUMMARY_CAUGHT, 0)))


## The Pokédex's summary in a `TSave.slot_info()` (empty when there is none).
static func summary_of(slot_info: Dictionary) -> Dictionary:
	var sections: Variant = slot_info.get("sections")
	if not sections is Dictionary:
		return {}
	var found: Variant = (sections as Dictionary).get(SECTION_ID, (sections as Dictionary).get(String(SECTION_ID)))
	return found as Dictionary if found is Dictionary else {}
