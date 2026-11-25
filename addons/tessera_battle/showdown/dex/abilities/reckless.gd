extends BattleAbility

func on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(move, "recoil"))) or (JS.getp(move, "hasCrashDamage"))):
		battle.debug("Reckless boost")
		return battle.chainModify([4915, 4096])
	return null
