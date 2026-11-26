class_name TBw2OptionRowToggle
extends TOptionRowToggle
## An on/off row as Black 2 / White 2 shows it: ON and OFF side by side with the current one
## framed.

## The ON value.
@export var on_choice: TBw2OptionChoice
## The OFF value.
@export var off_choice: TBw2OptionChoice


func _ready() -> void:
	super._ready()
	if on_choice != null:
		on_choice.chosen.connect(adjust.bind(1))
	if off_choice != null:
		off_choice.chosen.connect(adjust.bind(-1))


func _refresh() -> void:
	super._refresh()
	if option == null:
		return
	var on: bool = bool(current())
	if on_choice != null:
		on_choice.set_chosen(on)
	if off_choice != null:
		off_choice.set_chosen(not on)
