extends BattleMove

func priority_charge_callback(battle: Variant, source: Variant = null) -> Variant:
	source.addVolatile("chillyreception")
	return null

func condition__on_before_move(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (not JS.seq(JS.getp(move, "id"), "chillyreception")):
		return null
	battle.add("-prepare", source, "Chilly Reception", "[premajor]")
	return null
