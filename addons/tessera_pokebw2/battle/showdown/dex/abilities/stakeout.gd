extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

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
