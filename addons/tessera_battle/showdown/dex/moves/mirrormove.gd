extends BattleMove

func on_try_hit(battle: Variant, target: Variant = null, pokemon: Variant = null) -> Variant:
	var move: Variant = target.lastMove
	if ((((not (JS.truthy((null if JS.nullish(move) else JS.getp(JS.getp(move, "flags"), "mirror"))))) or (JS.getp(move, "isZ")))) or (JS.getp(move, "isMax"))):
		return false
	battle.actions.useMove(JS.getp(move, "id"), pokemon, {"target": target})
	return JS.NULL
