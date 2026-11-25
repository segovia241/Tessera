extends BattleAbility

func on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((JS.seq(JS.getp(effect, "id"), "psn")) or (JS.seq(JS.getp(effect, "id"), "tox"))):
		battle.heal(JS.div(target.baseMaxhp, 8))
		return false
	return null
