extends BattleItem

func on_after_move_secondary(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "category") == "Physical"):
		if ((JS.seq(JS.getp(move, "id"), "present")) and (JS.truthy(JS.getp(move, "heal")))):
			return null
		target.eatItem()
	return null

func on_eat(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.boost({"def": 1})
	return null
