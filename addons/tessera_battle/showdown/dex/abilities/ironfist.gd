extends BattleAbility

func on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "punch")):
		battle.debug("Iron Fist boost")
		return battle.chainModify([4915, 4096])
	return null
