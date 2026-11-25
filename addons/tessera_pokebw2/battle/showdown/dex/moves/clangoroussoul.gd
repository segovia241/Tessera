extends BattleMove

func on_try(battle: Variant, source: Variant = null) -> Variant:
	if (((JS.to_num(source.hp) <= (JS.div((source.maxhp * 33), 100)))) or (JS.seq(source.maxhp, 1))):
		return false
	return null

func on_try_hit(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if not (JS.truthy(battle.boost(JS.getp(move, "boosts")))):
		return JS.NULL
	JS.del(move, "boosts")
	return null

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.directDamage(JS.div((pokemon.maxhp * 33), 100))
	return null
