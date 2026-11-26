class_name TSummaryPageInfo
extends TSummaryPage
## The information page. Its rows are plain parts; what it adds is the markings: Interact enters
## them, the directions pick one, Interact toggles it and Cancel leaves. A click toggles one
## directly.

@export var markings: TSummaryMarkings


func _ready() -> void:
	if markings != null:
		markings.changed.connect(_on_markings_changed)


func _shown() -> void:
	if markings != null:
		markings.show_pokemon(pokemon)


func can_enter() -> bool:
	return markings != null and pokemon != null and not pokemon.egg


func enter() -> void:
	super()
	markings.editing = true


func leave() -> void:
	super()
	if markings != null:
		markings.editing = false


func page_action(action: StringName) -> bool:
	match action:
		&"move_up", &"move_left":
			markings.move(-1)
		&"move_down", &"move_right":
			markings.move(1)
		&"interact":
			markings.toggle()
		&"cancel":
			return false
	return true


func _on_markings_changed(value: int) -> void:
	action_done.emit(&"markings_changed", value)
