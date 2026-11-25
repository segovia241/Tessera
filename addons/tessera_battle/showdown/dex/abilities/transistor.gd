extends BattleAbility

func on_modify_atk(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Electric"):
		battle.debug("Transistor boost")
		return battle.chainModify([5325, 4096])
	return null

func on_modify_sp_a(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Electric"):
		battle.debug("Transistor boost")
		return battle.chainModify([5325, 4096])
	return null
