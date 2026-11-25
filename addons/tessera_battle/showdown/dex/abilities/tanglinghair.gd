extends BattleAbility

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if battle.checkMoveMakesContact(move, source, target, true):
		battle.add("-ability", target, "Tangling Hair")
		battle.boost({"spe": -1}, source, target, JS.NULL, true)
	return null
