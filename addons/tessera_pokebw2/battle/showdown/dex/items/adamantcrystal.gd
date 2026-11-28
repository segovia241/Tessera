extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_base_power(battle: Variant, basePower: Variant = null, user: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.seq(JS.getp(user.baseSpecies, "num"), 483)) and ((((JS.getp(move, "type") == "Steel")) or ((JS.getp(move, "type") == "Dragon"))))):
		return battle.chainModify([4915, 4096])
	return null

func on_take_item(battle: Variant, item: Variant = null, pokemon: Variant = null, source: Variant = null) -> Variant:
	if ((JS.seq((null if JS.nullish(source) else JS.getp(source.baseSpecies, "num")), 483)) or (JS.seq(JS.getp(pokemon.baseSpecies, "num"), 483))):
		return false
	return true
