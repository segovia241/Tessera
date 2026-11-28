extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-start", pokemon, "Syrup Bomb")
	return null

func condition__on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(battle.effectState, "source"))) and (not (JS.truthy(JS.getp(JS.getp(battle.effectState, "source"), "isActive"))))):
		pokemon.removeVolatile("syrupbomb")
	return null

func condition__on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.boost({"spe": -1}, pokemon, JS.getp(battle.effectState, "source"))
	return null

func condition__on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-end", pokemon, "Syrup Bomb", "[silent]")
	return null
