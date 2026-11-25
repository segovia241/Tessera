extends BattleItem

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if battle.checkMoveMakesContact(move, source, target):
		battle.damage(JS.div(source.baseMaxhp, 6), source, target)
	return null
