extends BattleMove

func condition__on_field_start(battle: Variant, field: Variant = null, source: Variant = null) -> Variant:
	battle.add("-fieldstart", "move: Water Sport", ("[of] " + JS.string(source)))
	return null

func condition__on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Fire"):
		battle.debug("water sport weaken")
		return battle.chainModify([1352, 4096])
	return null

func condition__on_field_end(battle: Variant) -> Variant:
	battle.add("-fieldend", "move: Water Sport")
	return null
