extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_ally_try_add_volatile(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if JS.includes(["attract", "disable", "encore", "healblock", "taunt", "torment"], JS.getp(status, "id")):
		if (JS.getp(effect, "effectType") == "Move"):
			var effectHolder: Variant = JS.getp(battle.effectState, "target")
			battle.add("-block", target, "ability: Aroma Veil", ("[of] " + JS.string(effectHolder)))
		return JS.NULL
	return null
