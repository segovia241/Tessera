extends BattleItem

func on_after_move_secondary(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "category") == "Special"):
		target.eatItem()
	return null

func on_eat(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.boost({"spd": 1})
	return null
