extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func damage_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	var damage: Variant = pokemon.hp
	pokemon.faint()
	return damage
