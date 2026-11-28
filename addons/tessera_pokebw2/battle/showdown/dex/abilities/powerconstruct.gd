extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((((not (JS.getp(pokemon.baseSpecies, "baseSpecies") == "Zygarde"))) or (pokemon.transformed))) or (not (JS.truthy(pokemon.hp)))):
		return null
	if ((JS.seq(JS.getp(pokemon.species, "id"), "zygardecomplete")) or ((JS.to_num(pokemon.hp) > JS.div(pokemon.maxhp, 2)))):
		return null
	battle.add("-activate", pokemon, "ability: Power Construct")
	pokemon.formeChange("Zygarde-Complete", battle.effect, true)
	pokemon.canMegaEvo = (false if JS.seq(pokemon.canMegaEvo, false) else battle.actions.canMegaEvo(pokemon))
	pokemon.formeRegression = true
	return null
