extends BattleMove

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	var move: Variant = target.lastMove
	if ((not (JS.truthy(move))) or (JS.getp(move, "isZ"))):
		return false
	if ((JS.getp(move, "isMax")) and (JS.truthy(JS.getp(move, "baseMove")))):
		move = battle.dex.moves.get_(JS.getp(move, "baseMove"))
	var ppDeducted: Variant = target.deductPP(JS.getp(move, "id"), 4)
	if not (JS.truthy(ppDeducted)):
		return false
	battle.add("-activate", target, "move: Spite", JS.getp(move, "name"), ppDeducted)
	return null
