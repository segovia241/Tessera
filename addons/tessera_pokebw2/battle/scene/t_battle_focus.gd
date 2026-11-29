class_name TBattleFocus
extends RefCounted
## Keeps a button drawn as chosen (its focus look) while the focus is on what it opened: the
## options of a Pokémon, the Yes / No of an item.


static func hold(button: Button, on: bool) -> void:
	if button == null:
		return
	for state: StringName in [&"normal", &"hover", &"disabled"]:
		if on:
			button.add_theme_stylebox_override(state, button.get_theme_stylebox(&"focus"))
		else:
			button.remove_theme_stylebox_override(state)
