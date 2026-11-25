extends BattleItem

func on_fractional_priority(battle: Variant, priority: Variant = null, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "category") == "Status")) and (pokemon.hasAbility("myceliummight"))):
		return null
	if (((priority <= 0)) and (battle.randomChance(1, 5))):
		battle.add("-activate", pokemon, "item: Quick Claw")
		return 0.1
	return null
