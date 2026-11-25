extends BattleMove

func priority_charge_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.addVolatile("beakblast")
	return null

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-singleturn", pokemon, "move: Beak Blast")
	return null

func condition__on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if battle.checkMoveMakesContact(move, source, target):
		source.trySetStatus("brn", target)
	return null

func on_after_move(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.removeVolatile("beakblast")
	return null
