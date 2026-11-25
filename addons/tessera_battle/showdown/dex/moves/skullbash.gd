extends BattleMove

func on_try_move(battle: Variant, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if attacker.removeVolatile(JS.getp(move, "id")):
		return null
	battle.add("-prepare", attacker, JS.getp(move, "name"))
	battle.boost({"def": 1}, attacker, attacker, move)
	if not (JS.truthy(battle.runEvent("ChargeMove", attacker, defender, move))):
		return null
	attacker.addVolatile("twoturnmove", defender)
	return JS.NULL
