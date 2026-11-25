extends BattleMove

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if ((JS.truthy(target.status)) or (not (target.runStatusImmunity("slp")))):
		return null
	if battle.randomChance(1, 2):
		return null
	target.addVolatile("yawn")
	return null

func on_after_sub_damage(battle: Variant, damage: Variant = null, target: Variant = null) -> Variant:
	if ((JS.truthy(target.status)) or (not (target.runStatusImmunity("slp")))):
		return null
	if battle.randomChance(1, 2):
		return null
	target.addVolatile("yawn")
	return null
