extends BattleAbility

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((not (JS.truthy(target.hp))) and (battle.checkMoveMakesContact(move, source, target, true))):
		battle.damage(JS.div(source.baseMaxhp, 4), source, target)
	return null
