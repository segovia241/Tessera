class_name TBw2DexNavSection
extends TBw2ChallengeTab
## One kind of encounter of the place on the DexNav screen (`TBw2DexNavScreen`): its name (a tab, as
## the Pokédex's filters), how many of its species the Pokédex has seen ("3 / 8", in every label of
## `count_labels`), and the tab's `button` for touch, which emits `chosen`.

@export var count_labels: Array[Label] = []

var kind: StringName = &""


func show_count(text: String) -> void:
	for label: Label in count_labels:
		if label != null:
			label.text = text
