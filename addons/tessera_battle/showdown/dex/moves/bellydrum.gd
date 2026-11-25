extends BattleMove

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if (((((JS.to_num(target.hp) <= JS.div(target.maxhp, 2))) or ((JS.to_num(JS.getp(target.boosts, "atk")) >= 6)))) or (JS.seq(target.maxhp, 1))):
		return false
	battle.directDamage(JS.div(target.maxhp, 2))
	battle.boost({"atk": 12}, target)
	return null
