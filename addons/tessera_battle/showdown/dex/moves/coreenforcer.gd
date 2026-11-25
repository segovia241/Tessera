extends BattleMove

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(target.getAbility(), "flags"), "cantsuppress")):
		return null
	if ((target.newlySwitched) or (JS.truthy(battle.queue.willMove(target)))):
		return null
	target.addVolatile("gastroacid")
	return null

func on_after_sub_damage(battle: Variant, damage: Variant = null, target: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(target.getAbility(), "flags"), "cantsuppress")):
		return null
	if ((target.newlySwitched) or (JS.truthy(battle.queue.willMove(target)))):
		return null
	target.addVolatile("gastroacid")
	return null
