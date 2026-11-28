extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if JS.seq(JS.getp(effect, "id"), "recoil"):
		if not (JS.truthy(battle.activeMove)):
			JS.throw_error(JS.error("Battle.activeMove is null", "Error"))
			return null
		if (not JS.seq(JS.getp(battle.activeMove, "id"), "struggle")):
			return JS.NULL
	return null
