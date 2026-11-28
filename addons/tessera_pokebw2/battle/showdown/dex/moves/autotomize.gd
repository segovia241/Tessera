extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var hasContrary: Variant = pokemon.hasAbility("contrary")
	if ((((not (hasContrary)) and (JS.seq(JS.getp(pokemon.boosts, "spe"), 6)))) or (((hasContrary) and (JS.seq(JS.getp(pokemon.boosts, "spe"), -6))))):
		return false
	return null

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	if (JS.to_num(pokemon.weighthg) > 1):
		pokemon.weighthg = JS.max_(1, (pokemon.weighthg - 1000))
		battle.add("-start", pokemon, "Autotomize")
	return null
