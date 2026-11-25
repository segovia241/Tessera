extends BattleAbility

func on_source_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var mod: Variant = 1
	if (JS.getp(move, "type") == "Fire"):
		mod = mod * 2
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "contact")):
		mod = JS.div(mod, 2)
	return battle.chainModify(mod)
