extends BattleMove

func condition__on_field_start(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-fieldactivate", "move: Fairy Lock")
	return null

func condition__on_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.tryTrap()
	return null
