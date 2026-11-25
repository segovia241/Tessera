extends BattleMove

func on_base_power(battle: Variant, basePower: Variant = null, pokemon: Variant = null) -> Variant:
	if battle.randomChance(3, 10):
		battle.attrLastMove("[anim] Fickle Beam All Out")
		battle.add("-activate", pokemon, "move: Fickle Beam")
		return battle.chainModify(2)
	return null
