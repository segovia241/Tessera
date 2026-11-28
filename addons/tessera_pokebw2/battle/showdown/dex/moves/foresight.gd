extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null) -> Variant:
	if JS.truthy(JS.getp(target.volatiles, "miracleeye")):
		return false
	return null

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-start", pokemon, "Foresight")
	return null

func condition__on_negate_immunity(battle: Variant, pokemon: Variant = null, type: Variant = null) -> Variant:
	if ((pokemon.hasType("Ghost")) and (JS.includes(["Normal", "Fighting"], type))):
		return false
	return null

func condition__on_modify_boost(battle: Variant, boosts: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(boosts, "evasion"))) and ((JS.to_num(JS.getp(boosts, "evasion")) > 0))):
		JS.setp(boosts, "evasion", 0)
	return null
