extends BattleItem

func on_after_move_secondary_self(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "sound")):
		target.useItem()
	return null
