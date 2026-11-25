extends BattleMove

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((JS.seq(target.status, "psn")) or (JS.seq(target.status, "tox"))):
		return (not not (JS.truthy(battle.boost({"atk": -1, "spa": -1, "spe": -1}, target, source, move))))
	return false
