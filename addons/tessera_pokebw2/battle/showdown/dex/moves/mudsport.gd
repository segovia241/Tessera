extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_field_start(battle: Variant, field: Variant = null, source: Variant = null) -> Variant:
	battle.add("-fieldstart", "move: Mud Sport", ("[of] " + JS.string(source)))
	return null

func condition__on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Electric"):
		battle.debug("mud sport weaken")
		return battle.chainModify([1352, 4096])
	return null

func condition__on_field_end(battle: Variant) -> Variant:
	battle.add("-fieldend", "move: Mud Sport")
	return null
