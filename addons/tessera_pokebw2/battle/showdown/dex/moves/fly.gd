extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_move(battle: Variant, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if attacker.removeVolatile(JS.getp(move, "id")):
		return null
	battle.add("-prepare", attacker, JS.getp(move, "name"))
	if not (JS.truthy(battle.runEvent("ChargeMove", attacker, defender, move))):
		return null
	attacker.addVolatile("twoturnmove", defender)
	return JS.NULL

func condition__on_invulnerability(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.includes(["gust", "twister", "skyuppercut", "thunder", "hurricane", "smackdown", "thousandarrows"], JS.getp(move, "id")):
		return null
	return false

func condition__on_source_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.seq(JS.getp(move, "id"), "gust")) or (JS.seq(JS.getp(move, "id"), "twister"))):
		return battle.chainModify(2)
	return null
