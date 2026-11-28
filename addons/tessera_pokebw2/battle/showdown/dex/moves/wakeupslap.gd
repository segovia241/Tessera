extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.seq(target.status, "slp")) or (target.hasAbility("comatose"))):
		battle.debug("BP doubled on sleeping target")
		return (JS.getp(move, "basePower") * 2)
	return JS.getp(move, "basePower")

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if JS.seq(target.status, "slp"):
		target.cureStatus()
	return null
