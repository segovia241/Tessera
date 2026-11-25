extends BattleAbility

func on_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.truthy(move)) and ((JS.to_num(JS.getp(target.getMoveHitData(move), "typeMod")) > 0))):
		return battle.chainModify([5120, 4096])
	return null
