extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var bp: Variant = JS.getp(move, "basePower")
	var rolloutData: Variant = JS.getp(pokemon.volatiles, "rollout")
	if JS.truthy((null if JS.nullish(rolloutData) else JS.getp(rolloutData, "hitCount"))):
		bp = bp * JS.num(pow(2, JS.getp(rolloutData, "contactHitCount")))
	if ((JS.truthy(rolloutData)) and ((not JS.seq(pokemon.status, "slp")))):
		JS.setp(rolloutData, "hitCount", JS.to_num(JS.getp(rolloutData, "hitCount")) + 1)
		JS.setp(rolloutData, "contactHitCount", JS.to_num(JS.getp(rolloutData, "contactHitCount")) + 1)
		if (JS.to_num(JS.getp(rolloutData, "hitCount")) < 5):
			JS.setp(rolloutData, "duration", 2)
	if JS.truthy(JS.getp(pokemon.volatiles, "defensecurl")):
		bp = bp * 2
	battle.debug(("BP: " + JS.string(bp)))
	return bp

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	if ((((JS.truthy(JS.getp(pokemon.volatiles, "rollout"))) or (JS.seq(pokemon.status, "slp")))) or (not (target))):
		return null
	pokemon.addVolatile("rollout")
	if JS.getp(move, "sourceEffect"):
		pokemon.lastMoveTargetLoc = pokemon.getLocOf(target)
	return null

func on_after_move(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var rolloutData: Variant = JS.getp(source.volatiles, "rollout")
	if ((JS.seq((null if JS.nullish(rolloutData) else JS.getp(rolloutData, "hitCount")), 5)) and ((JS.to_num(JS.getp(rolloutData, "contactHitCount")) < 5))):
		source.addVolatile("rolloutstorage")
		JS.setp(JS.getp(source.volatiles, "rolloutstorage"), "contactHitCount", JS.getp(rolloutData, "contactHitCount"))
	return null

func condition__on_start(battle: Variant) -> Variant:
	JS.setp(battle.effectState, "hitCount", 0)
	JS.setp(battle.effectState, "contactHitCount", 0)
	return null

func condition__on_residual(battle: Variant, target: Variant = null) -> Variant:
	if JS.seq((null if JS.nullish(target.lastMove) else JS.getp(target.lastMove, "id")), "struggle"):
		JS.del(target.volatiles, "rollout")
	return null
