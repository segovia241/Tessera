extends BattleAbility

func on_modify_move(battle: Variant, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "contact")):
		JS.del(JS.getp(move, "flags"), "protect")
	return null
