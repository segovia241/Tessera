extends BattleMove

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	var type: Variant = JS.getp(battle.dex.moves.get_(JS.getp(JS.getp(target.moveSlots, 0), "id")), "type")
	if ((target.hasType(type)) or (not (target.setType(type)))):
		return false
	battle.add("-start", target, "typechange", type)
	return null
