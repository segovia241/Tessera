class_name TBw2OptionRowChoice
extends TOptionRowChoice
## A choice row as Black 2 / White 2 shows it: every value side by side with the current one
## framed. An option with more values than fit (`max_inline`) falls back to the current value
## between the previous and next buttons.

## Where one `choice_scene` per value is added.
@export var choices_box: Container
## One value; its root is a `TBw2OptionChoice`.
@export var choice_scene: PackedScene
## The previous button, value and next button, shown instead when the values do not fit.
@export var single_box: Control
## The most values shown side by side.
@export var max_inline: int = 3

var parts: Array[TBw2OptionChoice] = []


func _refresh() -> void:
	super._refresh()
	if option == null or choices_box == null or choice_scene == null:
		return
	var list: Array[TSettings.Choice] = option.choice_list()
	var inline: bool = list.size() <= max_inline
	choices_box.visible = inline
	if single_box != null:
		single_box.visible = not inline
	if not inline:
		return
	if parts.size() != list.size():
		_build(list.size())
	var index: int = option.choice_index(current())
	for i: int in parts.size():
		parts[i].set_text(list[i].text())
		parts[i].set_chosen(i == index)


func choose(index: int) -> void:
	if option == null:
		return
	var list: Array[TSettings.Choice] = option.choice_list()
	if index >= 0 and index < list.size():
		TSettings.set_value(option.key, list[index].value)


func _build(count: int) -> void:
	for part: TBw2OptionChoice in parts:
		choices_box.remove_child(part)
		part.queue_free()
	parts.clear()
	for i: int in count:
		var part: TBw2OptionChoice = choice_scene.instantiate() as TBw2OptionChoice
		if part == null:
			return
		choices_box.add_child(part)
		part.chosen.connect(choose.bind(i))
		parts.append(part)
