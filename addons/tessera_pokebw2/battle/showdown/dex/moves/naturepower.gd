extends BattleMove

func on_try_hit(battle: Variant, target: Variant = null, pokemon: Variant = null) -> Variant:
	var move: Variant = "triattack"
	if battle.field.isTerrain("electricterrain"):
		move = "thunderbolt"
	elif battle.field.isTerrain("grassyterrain"):
		move = "energyball"
	elif battle.field.isTerrain("mistyterrain"):
		move = "moonblast"
	elif battle.field.isTerrain("psychicterrain"):
		move = "psychic"
	battle.actions.useMove(move, pokemon, {"target": target})
	return JS.NULL
