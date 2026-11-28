extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_fractional_priority(battle: Variant, priority: Variant = null, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "category") == "Status")) and (pokemon.hasAbility("myceliummight"))):
		return null
	if (((priority <= 0)) and ((((JS.to_num(pokemon.hp) <= JS.div(pokemon.maxhp, 4))) or ((((((JS.to_num(pokemon.hp) <= JS.div(pokemon.maxhp, 2))) and (pokemon.hasAbility("gluttony")))) and (JS.truthy(JS.getp(pokemon.abilityState, "gluttony")))))))):
		if pokemon.eatItem():
			battle.add("-activate", pokemon, "item: Custap Berry", "[consumed]")
			return 0.1
	return null

func on_eat(battle: Variant) -> Variant:
	pass
	return null
