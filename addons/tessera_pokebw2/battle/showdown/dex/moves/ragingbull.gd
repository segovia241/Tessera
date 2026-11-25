extends BattleMove

func on_try_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.side.removeSideCondition("reflect")
	pokemon.side.removeSideCondition("lightscreen")
	pokemon.side.removeSideCondition("auroraveil")
	return null

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	var _sw1: Variant = JS.getp(pokemon.species, "name")
	if JS.seq(_sw1, "Tauros-Paldea-Combat"):
		JS.setp(move, "type", "Fighting")
	elif JS.seq(_sw1, "Tauros-Paldea-Blaze"):
		JS.setp(move, "type", "Fire")
	elif JS.seq(_sw1, "Tauros-Paldea-Aqua"):
		JS.setp(move, "type", "Water")
	return null
