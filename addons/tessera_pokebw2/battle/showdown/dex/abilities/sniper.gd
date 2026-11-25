extends BattleAbility

func on_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.getp(target.getMoveHitData(move), "crit"):
		battle.debug("Sniper boost")
		return battle.chainModify(1.5)
	return null
