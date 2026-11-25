extends BattleAbility

func on_any_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (((not JS.seq(target, JS.getp(battle.effectState, "target")))) and (target.isAlly(JS.getp(battle.effectState, "target")))):
		battle.debug("Friend Guard weaken")
		return battle.chainModify(0.75)
	return null
