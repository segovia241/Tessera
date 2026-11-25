extends BattleAbility

func on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if ((attacker.gender) and (defender.gender)):
		if JS.seq(attacker.gender, defender.gender):
			battle.debug("Rivalry boost")
			return battle.chainModify(1.25)
		else:
			battle.debug("Rivalry weaken")
			return battle.chainModify(0.75)
	return null
