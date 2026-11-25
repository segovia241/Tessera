extends BattleAbility

func on_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (JS.to_num(JS.getp(target.getMoveHitData(move), "typeMod")) < 0):
		battle.debug("Tinted Lens boost")
		return battle.chainModify(2)
	return null
