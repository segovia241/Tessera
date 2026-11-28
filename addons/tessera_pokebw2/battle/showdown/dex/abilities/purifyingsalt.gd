extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_set_status(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (null if JS.nullish((effect)) else JS.getp((effect), "status")):
		battle.add("-immune", target, "[from] ability: Purifying Salt")
	return false

func on_try_add_volatile(battle: Variant, status: Variant = null, target: Variant = null) -> Variant:
	if JS.seq(JS.getp(status, "id"), "yawn"):
		battle.add("-immune", target, "[from] ability: Purifying Salt")
		return JS.NULL
	return null

func on_source_modify_atk(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Ghost"):
		battle.debug("Purifying Salt weaken")
		return battle.chainModify(0.5)
	return null

func on_source_modify_sp_a(battle: Variant, spa: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Ghost"):
		battle.debug("Purifying Salt weaken")
		return battle.chainModify(0.5)
	return null
