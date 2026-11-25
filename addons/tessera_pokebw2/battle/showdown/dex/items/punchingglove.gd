extends BattleItem

func on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "punch")):
		battle.debug("Punching Glove boost")
		return battle.chainModify([4506, 4096])
	return null

func on_modify_move(battle: Variant, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "punch")):
		JS.del(JS.getp(move, "flags"), "contact")
	return null
