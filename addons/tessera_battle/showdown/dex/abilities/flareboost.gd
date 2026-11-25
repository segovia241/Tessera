extends BattleAbility

func on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if ((JS.seq(attacker.status, "brn")) and ((JS.getp(move, "category") == "Special"))):
		return battle.chainModify(1.5)
	return null
