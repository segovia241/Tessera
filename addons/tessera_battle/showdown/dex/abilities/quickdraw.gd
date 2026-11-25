extends BattleAbility

func on_fractional_priority(battle: Variant, priority: Variant = null, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (((not (JS.getp(move, "category") == "Status"))) and (battle.randomChance(3, 10))):
		battle.add("-activate", pokemon, "ability: Quick Draw")
		return 0.1
	return null
