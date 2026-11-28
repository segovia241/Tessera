extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, pokemon: Variant = null, source: Variant = null) -> Variant:
	var item: Variant = pokemon.getItem()
	if ((((JS.getp(item, "isBerry")) or (JS.getp(item, "isGem")))) and (pokemon.takeItem(source))):
		battle.add("-enditem", pokemon, JS.getp(item, "name"), "[from] move: Incinerate")
	return null
