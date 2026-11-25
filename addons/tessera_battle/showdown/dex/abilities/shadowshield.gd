extends BattleAbility

func on_source_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (JS.to_num(target.hp) >= JS.to_num(target.maxhp)):
		battle.debug("Shadow Shield weaken")
		return battle.chainModify(0.5)
	return null
