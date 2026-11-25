extends BattleAbility

func on_modify_atk(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Dragon"):
		battle.debug("Dragon's Maw boost")
		return battle.chainModify(1.5)
	return null

func on_modify_sp_a(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Dragon"):
		battle.debug("Dragon's Maw boost")
		return battle.chainModify(1.5)
	return null
