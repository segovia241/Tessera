extends BattleAbility

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if battle.checkMoveMakesContact(move, source, target):
		if battle.randomChance(3, 10):
			source.trySetStatus("psn", target)
	return null
