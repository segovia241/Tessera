extends BattleMove

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if pokemon.terastallized:
		return false
	battle.add("-start", pokemon, "Tar Shot")
	return null

func condition__on_effectiveness(battle: Variant, typeMod: Variant = null, target: Variant = null, type: Variant = null, move: Variant = null) -> Variant:
	if (not (JS.getp(move, "type") == "Fire")):
		return null
	if not (target):
		return null
	if (not JS.seq(type, JS.getp(target.getTypes(), 0))):
		return null
	return (typeMod + 1)
