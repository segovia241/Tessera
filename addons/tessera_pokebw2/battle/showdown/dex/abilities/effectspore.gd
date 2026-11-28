extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((battle.checkMoveMakesContact(move, source, target)) and (source.runStatusImmunity("powder"))):
		var r: Variant = battle.random(100)
		if (r < 11):
			source.trySetStatus("slp", target)
		elif (r < 21):
			source.trySetStatus("par", target)
		elif (r < 30):
			source.trySetStatus("psn", target)
	return null
