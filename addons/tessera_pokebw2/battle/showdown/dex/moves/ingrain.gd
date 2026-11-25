extends BattleMove

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-start", pokemon, "move: Ingrain")
	return null

func condition__on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.heal(JS.div(pokemon.baseMaxhp, 16))
	return null

func condition__on_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.tryTrap()
	return null

func condition__on_drag_out(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-activate", pokemon, "move: Ingrain")
	return JS.NULL
