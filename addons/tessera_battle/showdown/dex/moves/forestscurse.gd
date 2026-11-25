extends BattleMove

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if target.hasType("Grass"):
		return false
	if not (target.addType("Grass")):
		return false
	battle.add("-start", target, "typeadd", "Grass", "[from] move: Forest's Curse")
	return null
