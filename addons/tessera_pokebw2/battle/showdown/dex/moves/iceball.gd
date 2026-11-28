extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var bp: Variant = JS.getp(move, "basePower")
	var iceballData: Variant = JS.getp(pokemon.volatiles, "iceball")
	if JS.truthy((null if JS.nullish(iceballData) else JS.getp(iceballData, "hitCount"))):
		bp = bp * JS.num(pow(2, JS.getp(iceballData, "contactHitCount")))
	if ((JS.truthy(iceballData)) and ((not JS.seq(pokemon.status, "slp")))):
		JS.setp(iceballData, "hitCount", JS.to_num(JS.getp(iceballData, "hitCount")) + 1)
		JS.setp(iceballData, "contactHitCount", JS.to_num(JS.getp(iceballData, "contactHitCount")) + 1)
		if (JS.to_num(JS.getp(iceballData, "hitCount")) < 5):
			JS.setp(iceballData, "duration", 2)
	if JS.truthy(JS.getp(pokemon.volatiles, "defensecurl")):
		bp = bp * 2
	battle.debug(("BP: " + JS.string(bp)))
	return bp

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	if ((((JS.truthy(JS.getp(pokemon.volatiles, "iceball"))) or (JS.seq(pokemon.status, "slp")))) or (not (target))):
		return null
	pokemon.addVolatile("iceball")
	if JS.getp(move, "sourceEffect"):
		pokemon.lastMoveTargetLoc = pokemon.getLocOf(target)
	return null

func on_after_move(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var iceballData: Variant = JS.getp(source.volatiles, "iceball")
	if ((JS.seq((null if JS.nullish(iceballData) else JS.getp(iceballData, "hitCount")), 5)) and ((JS.to_num(JS.getp(iceballData, "contactHitCount")) < 5))):
		source.addVolatile("rolloutstorage")
		JS.setp(JS.getp(source.volatiles, "rolloutstorage"), "contactHitCount", JS.getp(iceballData, "contactHitCount"))
	return null

func condition__on_start(battle: Variant) -> Variant:
	JS.setp(battle.effectState, "hitCount", 0)
	JS.setp(battle.effectState, "contactHitCount", 0)
	return null

func condition__on_residual(battle: Variant, target: Variant = null) -> Variant:
	if JS.seq((null if JS.nullish(target.lastMove) else JS.getp(target.lastMove, "id")), "struggle"):
		JS.del(target.volatiles, "iceball")
	return null
