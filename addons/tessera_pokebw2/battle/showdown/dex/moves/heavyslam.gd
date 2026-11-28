extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null) -> Variant:
	var targetWeight: Variant = target.getWeight()
	var pokemonWeight: Variant = pokemon.getWeight()
	var bp: Variant = null
	if (pokemonWeight >= (targetWeight * 5)):
		bp = 120
	elif (pokemonWeight >= (targetWeight * 4)):
		bp = 100
	elif (pokemonWeight >= (targetWeight * 3)):
		bp = 80
	elif (pokemonWeight >= (targetWeight * 2)):
		bp = 60
	else:
		bp = 40
	battle.debug(("BP: " + JS.string(bp)))
	return bp

func on_try_hit(battle: Variant, target: Variant = null, pokemon: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(target.volatiles, "dynamax")):
		battle.add("-fail", pokemon, "Dynamax")
		battle.attrLastMove("[still]")
		return JS.NULL
	return null
