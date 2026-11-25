extends BattleAbility

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.includes(["Water", "Fire"], JS.getp(move, "type")):
		battle.boost({"spe": 6})
	return null
