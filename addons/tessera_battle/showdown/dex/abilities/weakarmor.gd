extends BattleAbility

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "category") == "Physical"):
		battle.boost({"def": -1, "spe": 2}, target, target)
	return null
