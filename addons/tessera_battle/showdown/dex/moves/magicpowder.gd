extends BattleMove

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if (((JS.join(target.getTypes()) == "Psychic")) or (not (target.setType("Psychic")))):
		return false
	battle.add("-start", target, "typechange", "Psychic")
	return null
