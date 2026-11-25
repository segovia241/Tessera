extends BattleItem

func on_modify_move(battle: Variant, move: Variant = null) -> Variant:
	if JS.getp(move, "multiaccuracy"):
		JS.del(move, "multiaccuracy")
	return null
