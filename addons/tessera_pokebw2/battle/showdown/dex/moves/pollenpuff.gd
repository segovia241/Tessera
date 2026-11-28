extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if source.isAlly(target):
		JS.setp(move, "basePower", 0)
		JS.setp(move, "infiltrates", true)
	return null

func on_try_move(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((source.isAlly(target)) and (JS.truthy(JS.getp(source.volatiles, "healblock")))):
		battle.attrLastMove("[still]")
		battle.add("cant", source, "move: Heal Block", move)
		return false
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if source.isAlly(target):
		if not (JS.truthy(battle.heal(JS.floor_((target.baseMaxhp * 0.5))))):
			return battle.NOT_FAIL
	return null
