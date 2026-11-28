extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((not (JS.truthy(target.hp))) and (battle.checkMoveMakesContact(move, source, target, true))):
		battle.damage(JS.div(source.baseMaxhp, 4), source, target)
	return null
