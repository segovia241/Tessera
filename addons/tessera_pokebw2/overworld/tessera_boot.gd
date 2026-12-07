extends RefCounted
## Registers the field's `sneak` action (Y): held, the player walks slowly and the wild Pokémon on the
## map do not notice them (`TBw2WildController.notices`).

const SNEAK_ACTION: StringName = &"sneak"


static func boot() -> void:
	if TGameInput.default_buttons(SNEAK_ACTION).is_empty():
		TGameInput.register(SNEAK_ACTION, PackedInt32Array([TPad.Y]))
