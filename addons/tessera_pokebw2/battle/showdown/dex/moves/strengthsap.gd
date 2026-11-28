extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if JS.seq(JS.getp(target.boosts, "atk"), -6):
		return false
	var atk: Variant = target.getStat("atk", false, true)
	var success: Variant = battle.boost({"atk": -1}, target, source, JS.NULL, false, true)
	return (not not (((JS.truthy(battle.heal(atk, source, target))) or (JS.truthy(success)))))
