extends BattleAbility

func on_modify_atk(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null) -> Variant:
	if not (JS.truthy(defender.activeTurns)):
		battle.debug("Stakeout boost")
		return battle.chainModify(2)
	return null

func on_modify_sp_a(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null) -> Variant:
	if not (JS.truthy(defender.activeTurns)):
		battle.debug("Stakeout boost")
		return battle.chainModify(2)
	return null
