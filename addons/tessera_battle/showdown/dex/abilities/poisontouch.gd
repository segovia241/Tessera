extends BattleAbility

func on_source_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((target.hasAbility("shielddust")) or (target.hasItem("covertcloak"))):
		return null
	if battle.checkMoveMakesContact(move, target, source):
		if battle.randomChance(3, 10):
			target.trySetStatus("psn", source)
	return null
