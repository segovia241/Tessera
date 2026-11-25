extends BattleAbility

func on_modify_atk(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "type") == "Grass")) and ((JS.to_num(attacker.hp) <= JS.div(attacker.maxhp, 3)))):
		battle.debug("Overgrow boost")
		return battle.chainModify(1.5)
	return null

func on_modify_sp_a(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "type") == "Grass")) and ((JS.to_num(attacker.hp) <= JS.div(attacker.maxhp, 3)))):
		battle.debug("Overgrow boost")
		return battle.chainModify(1.5)
	return null
