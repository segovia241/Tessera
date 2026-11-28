extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if pokemon.ignoringItem():
		return null
	var item: Variant = pokemon.getItem()
	if ((((JS.truthy(JS.getp(item, "id"))) and (JS.getp(item, "onPlate")))) and (not (JS.getp(item, "zMove")))):
		JS.setp(move, "type", JS.getp(item, "onPlate"))
	return null
