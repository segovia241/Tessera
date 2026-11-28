extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(JS.getp(move, "flags"), "sound"))) and (not (JS.truthy(JS.getp(pokemon.volatiles, "dynamax"))))):
		JS.setp(move, "type", "Water")
	return null
