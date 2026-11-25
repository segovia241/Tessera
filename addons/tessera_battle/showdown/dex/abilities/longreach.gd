extends BattleAbility

func on_modify_move(battle: Variant, move: Variant = null) -> Variant:
	JS.del(JS.getp(move, "flags"), "contact")
	return null
