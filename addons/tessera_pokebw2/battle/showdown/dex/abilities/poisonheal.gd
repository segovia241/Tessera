extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((JS.seq(JS.getp(effect, "id"), "psn")) or (JS.seq(JS.getp(effect, "id"), "tox"))):
		battle.heal(JS.div(target.baseMaxhp, 8))
		return false
	return null
