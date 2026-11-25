extends BattleAbility

func on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "sound")):
		battle.debug("Punk Rock boost")
		return battle.chainModify([5325, 4096])
	return null

func on_source_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "sound")):
		battle.debug("Punk Rock weaken")
		return battle.chainModify(0.5)
	return null
