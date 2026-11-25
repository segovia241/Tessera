extends BattleMove

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	JS.setp(move, "type", "???")
	battle.add("-activate", pokemon, "move: Struggle")
	return null
