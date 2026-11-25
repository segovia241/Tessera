extends BattleAbility

func on_any_faint(battle: Variant) -> Variant:
	battle.boost({"spa": 1}, JS.getp(battle.effectState, "target"))
	return null
