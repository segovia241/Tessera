extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if ((JS.truthy(target.status)) or (not (target.runStatusImmunity("slp")))):
		return null
	if battle.randomChance(1, 2):
		return null
	target.addVolatile("yawn")
	return null

func on_after_sub_damage(battle: Variant, damage: Variant = null, target: Variant = null) -> Variant:
	if ((JS.truthy(target.status)) or (not (target.runStatusImmunity("slp")))):
		return null
	if battle.randomChance(1, 2):
		return null
	target.addVolatile("yawn")
	return null
