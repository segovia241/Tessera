extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, pokemon: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((JS.truthy(effect)) and (JS.includes(["costar", "imposter", "psychup", "transform"], JS.getp(effect, "id")))):
		battle.add("-start", pokemon, "move: Laser Focus", "[silent]")
	else:
		battle.add("-start", pokemon, "move: Laser Focus")
	return null

func condition__on_restart(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.setp(battle.effectState, "duration", 2)
	battle.add("-start", pokemon, "move: Laser Focus")
	return null

func condition__on_modify_crit_ratio(battle: Variant, critRatio: Variant = null) -> Variant:
	return 5

func condition__on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-end", pokemon, "move: Laser Focus", "[silent]")
	return null
