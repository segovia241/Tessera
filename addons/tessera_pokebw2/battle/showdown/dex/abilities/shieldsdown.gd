extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((not (JS.getp(pokemon.baseSpecies, "baseSpecies") == "Minior"))) or (pokemon.transformed)):
		return null
	if (JS.to_num(pokemon.hp) > JS.div(pokemon.maxhp, 2)):
		if (not (JS.getp(pokemon.species, "forme") == "Meteor")):
			pokemon.formeChange("Minior-Meteor")
	else:
		if (JS.getp(pokemon.species, "forme") == "Meteor"):
			pokemon.formeChange(JS.getp(pokemon.set_, "species"))
	return null

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((((not (JS.getp(pokemon.baseSpecies, "baseSpecies") == "Minior"))) or (pokemon.transformed))) or (not (JS.truthy(pokemon.hp)))):
		return null
	if (JS.to_num(pokemon.hp) > JS.div(pokemon.maxhp, 2)):
		if (not (JS.getp(pokemon.species, "forme") == "Meteor")):
			pokemon.formeChange("Minior-Meteor")
	else:
		if (JS.getp(pokemon.species, "forme") == "Meteor"):
			pokemon.formeChange(JS.getp(pokemon.set_, "species"))
	return null

func on_set_status(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (((not JS.seq(JS.getp(target.species, "id"), "miniormeteor"))) or (target.transformed)):
		return null
	if (null if JS.nullish((effect)) else JS.getp((effect), "status")):
		battle.add("-immune", target, "[from] ability: Shields Down")
	return false

func on_try_add_volatile(battle: Variant, status: Variant = null, target: Variant = null) -> Variant:
	if (((not JS.seq(JS.getp(target.species, "id"), "miniormeteor"))) or (target.transformed)):
		return null
	if (not JS.seq(JS.getp(status, "id"), "yawn")):
		return null
	battle.add("-immune", target, "[from] ability: Shields Down")
	return JS.NULL
