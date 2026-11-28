extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((JS.to_num(pokemon.hp) <= JS.div(pokemon.maxhp, 4))) or ((((((JS.to_num(pokemon.hp) <= JS.div(pokemon.maxhp, 2))) and (pokemon.hasAbility("gluttony")))) and (JS.truthy(JS.getp(pokemon.abilityState, "gluttony")))))):
		pokemon.eatItem()
	return null

func on_eat(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.addVolatile("micleberry")
	return null

func condition__on_source_accuracy(battle: Variant, accuracy: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if not (JS.getp(move, "ohko")):
		battle.add("-enditem", source, "Micle Berry")
		source.removeVolatile("micleberry")
		if (JS.type_of(accuracy) == "number"):
			return battle.chainModify([4915, 4096])
	return null
