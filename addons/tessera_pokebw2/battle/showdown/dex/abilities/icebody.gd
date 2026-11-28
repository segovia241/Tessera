extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_weather(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((JS.seq(JS.getp(effect, "id"), "hail")) or (JS.seq(JS.getp(effect, "id"), "snowscape"))):
		battle.heal(JS.div(target.baseMaxhp, 16))
	return null

func on_immunity(battle: Variant, type: Variant = null, pokemon: Variant = null) -> Variant:
	if (type == "hail"):
		return false
	return null
