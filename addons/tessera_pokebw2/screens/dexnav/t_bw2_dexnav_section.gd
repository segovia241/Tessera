class_name TBw2DexNavSection
extends TBw2ChallengeTab
## One kind of encounter of the place on the DexNav screen (`TBw2DexNavScreen`): its name (a tab, as
## the Pokédex's filters), how many of its species the Pokédex has seen ("3 / 8", in every label of
## `count_labels`), and `button` for touch, which emits `chosen`.

signal chosen(section: TBw2DexNavSection)

@export var count_labels: Array[Label] = []
@export var button: BaseButton

var kind: StringName = &""


func _ready() -> void:
	if button != null and not button.pressed.is_connected(_on_pressed):
		button.pressed.connect(_on_pressed)


func show_count(text: String) -> void:
	for label: Label in count_labels:
		if label != null:
			label.text = text


func _on_pressed() -> void:
	chosen.emit(self)
