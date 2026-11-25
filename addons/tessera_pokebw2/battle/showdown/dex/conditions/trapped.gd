extends BattleCondition

func on_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.tryTrap()
	return null

func on_start(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-activate", target, "trapped")
	return null
