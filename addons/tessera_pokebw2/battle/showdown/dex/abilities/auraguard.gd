extends BattleAbility

func on_source_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "contact")):
		return battle.chainModify(0.5)
	return null
