class_name TBagSavePreview
extends Control
## The money of a save before it is loaded (`TSavePreviews`), read from the summary the bag section
## (`TBagSection`) stores next to its data. Hidden when the save has no bag.

## Shows the amount, written with `money_key`.
@export var money_label: Label
## The translation key of the amount, with `{money}`.
@export var money_key: String = "BAG_MONEY"


func show_save(slot_info: Dictionary) -> void:
	var summary: Dictionary = summary_of(slot_info)
	visible = summary.has(TBagSection.SUMMARY_MONEY)
	if money_label != null and visible:
		money_label.text = tr(money_key).format({"money": int(summary[TBagSection.SUMMARY_MONEY])})


## The bag's summary in a `TSave.slot_info()` (empty when there is none).
static func summary_of(slot_info: Dictionary) -> Dictionary:
	var sections: Variant = slot_info.get("sections")
	if not sections is Dictionary:
		return {}
	var found: Variant = (sections as Dictionary).get(TBagSection.ID, (sections as Dictionary).get(String(TBagSection.ID)))
	return found as Dictionary if found is Dictionary else {}
