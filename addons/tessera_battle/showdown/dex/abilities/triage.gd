extends BattleAbility

func on_modify_priority(battle: Variant, priority: Variant = null, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy((null if JS.nullish(move) else JS.getp(JS.getp(move, "flags"), "heal"))):
		return (priority + 3)
	return null
