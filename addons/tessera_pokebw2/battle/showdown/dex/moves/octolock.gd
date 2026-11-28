extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_immunity(battle: Variant, target: Variant = null) -> Variant:
	return battle.dex.getImmunity("trapped", target)

func condition__on_start(battle: Variant, pokemon: Variant = null, source: Variant = null) -> Variant:
	battle.add("-start", pokemon, "move: Octolock", ("[of] " + JS.string(source)))
	return null

func condition__on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	var source: Variant = JS.getp(battle.effectState, "source")
	if ((JS.truthy(source)) and (((((not (JS.truthy(JS.getp(source, "isActive")))) or ((JS.to_num(JS.getp(source, "hp")) <= 0)))) or (not (JS.truthy(JS.getp(source, "activeTurns"))))))):
		JS.del(pokemon.volatiles, "octolock")
		battle.add("-end", pokemon, "Octolock", "[partiallytrapped]", "[silent]")
		return null
	battle.boost({"def": -1, "spd": -1}, pokemon, source, battle.dex.getActiveMove("octolock"))
	return null

func condition__on_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.truthy((null if JS.nullish(JS.getp(battle.effectState, "source")) else JS.getp(JS.getp(battle.effectState, "source"), "isActive"))):
		pokemon.tryTrap()
	return null
