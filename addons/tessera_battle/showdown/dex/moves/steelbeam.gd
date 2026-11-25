extends BattleMove

func on_move_fail(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(move, "multihit")):
		return null
	battle.damage(JS.round_(JS.div(source.maxhp, 2)), source, source, battle.dex.conditions.get_("Steel Beam"))
	return null
