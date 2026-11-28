extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-start", pokemon, "ability: Slow Start")
	JS.setp(battle.effectState, "counter", 5)
	return null

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((JS.truthy(pokemon.activeTurns)) and (JS.truthy(JS.getp(battle.effectState, "counter")))):
		JS.setp(battle.effectState, "counter", JS.to_num(JS.getp(battle.effectState, "counter")) - 1)
		if not (JS.truthy(JS.getp(battle.effectState, "counter"))):
			battle.add("-end", pokemon, "Slow Start")
			JS.del(battle.effectState, "counter")
	return null

func on_modify_atk(battle: Variant, atk: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.truthy(JS.getp(battle.effectState, "counter")):
		return battle.chainModify(0.5)
	return null

func on_modify_spe(battle: Variant, spe: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.truthy(JS.getp(battle.effectState, "counter")):
		return battle.chainModify(0.5)
	return null

func on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((JS.getp(pokemon, "beingCalledBack")) or (not (JS.truthy(JS.getp(battle.effectState, "counter"))))):
		return null
	battle.add("-end", pokemon, "Slow Start", "[silent]")
	return null
