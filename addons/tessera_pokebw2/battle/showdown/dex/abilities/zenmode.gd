extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((not (JS.getp(pokemon.baseSpecies, "baseSpecies") == "Darmanitan"))) or (pokemon.transformed)):
		return null
	if (((JS.to_num(pokemon.hp) <= JS.div(pokemon.maxhp, 2))) and (not (JS.includes(["Zen", "Galar-Zen"], JS.getp(pokemon.species, "forme"))))):
		pokemon.addVolatile("zenmode")
	elif (((JS.to_num(pokemon.hp) > JS.div(pokemon.maxhp, 2))) and (JS.includes(["Zen", "Galar-Zen"], JS.getp(pokemon.species, "forme")))):
		pokemon.addVolatile("zenmode")
		pokemon.removeVolatile("zenmode")
	return null

func on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((not (JS.truthy(JS.getp(JS.getp(pokemon, "volatiles"), "zenmode")))) or (not (JS.truthy(JS.getp(pokemon, "hp"))))):
		return null
	JS.setp(pokemon, "transformed", false)
	JS.del(JS.getp(pokemon, "volatiles"), "zenmode")
	if (((JS.getp(JS.getp(pokemon, "species"), "baseSpecies") == "Darmanitan")) and (JS.truthy(JS.getp(JS.getp(pokemon, "species"), "battleOnly")))):
		JS.call_method(pokemon, "formeChange", [JS.getp(JS.getp(pokemon, "species"), "battleOnly"), battle.effect, false, "0", "[silent]"])
	return null

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.getp(pokemon.species, "name").contains("Galar")):
		if (not JS.seq(JS.getp(pokemon.species, "id"), "darmanitanzen")):
			pokemon.formeChange("Darmanitan-Zen")
	else:
		if (not JS.seq(JS.getp(pokemon.species, "id"), "darmanitangalarzen")):
			pokemon.formeChange("Darmanitan-Galar-Zen")
	return null

func condition__on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.includes(["Zen", "Galar-Zen"], JS.getp(pokemon.species, "forme")):
		pokemon.formeChange(JS.getp(pokemon.species, "battleOnly"))
	return null
