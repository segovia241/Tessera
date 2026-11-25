extends BattleMove

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if source.isAlly(target):
		JS.setp(move, "basePower", 0)
		JS.setp(move, "infiltrates", true)
	return null

func on_try_move(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((source.isAlly(target)) and (JS.truthy(JS.getp(source.volatiles, "healblock")))):
		battle.attrLastMove("[still]")
		battle.add("cant", source, "move: Heal Block", move)
		return false
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if source.isAlly(target):
		if not (JS.truthy(battle.heal(JS.floor_((target.baseMaxhp * 0.5))))):
			return battle.NOT_FAIL
	return null
