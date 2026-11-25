extends BattleMove

func on_effectiveness(battle: Variant, typeMod: Variant = null, target: Variant = null, type: Variant = null, move: Variant = null) -> Variant:
	if (not (JS.getp(move, "type") == "Ground")):
		return null
	if not (target):
		return null
	if not (target.runImmunity("Ground")):
		if target.hasType("Flying"):
			return 0
	return null
