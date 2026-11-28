extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	var types: Variant = pokemon.getTypes()
	var type: Variant = JS.getp(types, 0)
	if (type == "Bird"):
		type = "???"
	if (((type == "???")) and (JS.getp(types, 1))):
		type = JS.getp(types, 1)
	JS.setp(move, "type", type)
	return null
