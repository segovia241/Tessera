extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.seq(pokemon.status, "par"):
		battle.add("-activate", pokemon, "ability: Limber")
		pokemon.cureStatus()
	return null

func on_set_status(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (not JS.seq(JS.getp(status, "id"), "par")):
		return null
	if (null if JS.nullish((effect)) else JS.getp((effect), "status")):
		battle.add("-immune", target, "[from] ability: Limber")
	return false
