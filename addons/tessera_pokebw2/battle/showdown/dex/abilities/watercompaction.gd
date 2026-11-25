extends BattleAbility

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Water"):
		battle.boost({"def": 2})
	return null
