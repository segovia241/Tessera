extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func damage_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	var lastDamagedBy: Variant = pokemon.getLastDamagedBy(true)
	if (not (lastDamagedBy == null)):
		var _t1: Variant = ((JS.getp(lastDamagedBy, "damage") * 1.5))
		return (_t1 if JS.truthy(_t1) else 1)
	return 0

func on_try(battle: Variant, source: Variant = null) -> Variant:
	var lastDamagedBy: Variant = source.getLastDamagedBy(true)
	if not ((null if JS.nullish(lastDamagedBy) else JS.getp(lastDamagedBy, "thisTurn"))):
		return false
	return null

func on_modify_target(battle: Variant, targetRelayVar: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var lastDamagedBy: Variant = source.getLastDamagedBy(true)
	if JS.truthy(lastDamagedBy):
		JS.setp(targetRelayVar, "target", battle.getAtSlot(JS.getp(lastDamagedBy, "slot")))
	return null
