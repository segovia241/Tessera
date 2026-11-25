extends BattleMove

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var success: Variant = false
	if battle.field.isTerrain("grassyterrain"):
		success = (not not (JS.truthy(battle.heal(battle.modify(target.baseMaxhp, 0.667)))))
	else:
		success = (not not (JS.truthy(battle.heal(JS.ceil_((target.baseMaxhp * 0.5))))))
	if ((success) and (not (target.isAlly(source)))):
		target.staleness = "external"
	if not (success):
		battle.add("-fail", target, "heal")
		return battle.NOT_FAIL
	return success
