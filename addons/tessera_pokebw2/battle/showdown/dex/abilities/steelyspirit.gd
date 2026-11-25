extends BattleAbility

func on_ally_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Steel"):
		battle.debug("Steely Spirit boost")
		return battle.chainModify(1.5)
	return null
