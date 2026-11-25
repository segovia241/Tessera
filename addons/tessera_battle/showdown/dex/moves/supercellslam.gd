extends BattleMove

func on_move_fail(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	battle.damage(JS.div(source.baseMaxhp, 2), source, source, battle.dex.conditions.get_("Supercell Slam"))
	return null
