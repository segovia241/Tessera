extends BattleAbility

func on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "slicing")):
		battle.debug("Sharpness boost")
		return battle.chainModify(1.5)
	return null
