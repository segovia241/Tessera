extends BattleMove

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if JS.seq(battle.activePerHalf, 1):
		return false
	var action: Variant = battle.queue.willMove(target)
	if not (JS.truthy(action)):
		return false
	JS.setp(action, "order", 201)
	battle.add("-activate", target, "move: Quash")
	return null
