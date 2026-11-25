extends BattleMove

func on_try(battle: Variant, source: Variant = null, target: Variant = null) -> Variant:
	var action: Variant = battle.queue.willMove(target)
	var move: Variant = (JS.getp(action, "move") if JS.seq((null if JS.nullish(action) else JS.getp(action, "choice")), "move") else JS.NULL)
	if ((((not (JS.truthy(move))) or ((((JS.getp(move, "category") == "Status")) and ((not JS.seq(JS.getp(move, "id"), "mefirst"))))))) or (JS.truthy(JS.getp(target.volatiles, "mustrecharge")))):
		return false
	return null
