extends BattleMove

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if JS.seq(battle.activePerHalf, 1):
		return false
	var action: Variant = battle.queue.willMove(target)
	if JS.truthy(action):
		battle.queue.prioritizeAction(action)
		battle.add("-activate", target, "move: After You")
	else:
		return false
	return null
