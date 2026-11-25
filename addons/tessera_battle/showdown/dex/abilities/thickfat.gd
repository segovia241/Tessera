extends BattleAbility

func on_source_modify_atk(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "type") == "Ice")) or ((JS.getp(move, "type") == "Fire"))):
		battle.debug("Thick Fat weaken")
		return battle.chainModify(0.5)
	return null

func on_source_modify_sp_a(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "type") == "Ice")) or ((JS.getp(move, "type") == "Fire"))):
		battle.debug("Thick Fat weaken")
		return battle.chainModify(0.5)
	return null
