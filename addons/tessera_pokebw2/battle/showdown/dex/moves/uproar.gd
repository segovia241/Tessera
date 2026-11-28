extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null) -> Variant:
	var activeTeam: Variant = target.side.activeTeam()
	var foeActiveTeam: Variant = target.side.foe.activeTeam()
	var _it1: Variant = JS.iter(JS.entries_of(activeTeam))
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var _t3: Variant = _it1[_i2]
		var i: Variant = JS.getp(_t3, 0)
		var allyActive: Variant = JS.getp(_t3, 1)
		_i2 += 1
		if JS.seq((null if JS.nullish(allyActive) else allyActive.status), "slp"):
			allyActive.cureStatus()
		var foeActive: Variant = JS.getp(foeActiveTeam, i)
		if JS.seq((null if JS.nullish(foeActive) else foeActive.status), "slp"):
			foeActive.cureStatus()
	return null

func condition__on_start(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-start", target, "Uproar")
	return null

func condition__on_residual(battle: Variant, target: Variant = null) -> Variant:
	if JS.truthy(JS.getp(target.volatiles, "throatchop")):
		target.removeVolatile("uproar")
		return null
	if JS.seq((null if JS.nullish(target.lastMove) else JS.getp(target.lastMove, "id")), "struggle"):
		JS.del(target.volatiles, "uproar")
	battle.add("-start", target, "Uproar", "[upkeep]")
	return null

func condition__on_end(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-end", target, "Uproar")
	return null

func condition__on_any_set_status(battle: Variant, status: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.seq(JS.getp(status, "id"), "slp"):
		if JS.seq(pokemon, JS.getp(battle.effectState, "target")):
			battle.add("-fail", pokemon, "slp", "[from] Uproar", "[msg]")
		else:
			battle.add("-fail", pokemon, "slp", "[from] Uproar")
		return JS.NULL
	return null
