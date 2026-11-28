extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((target.beingCalledBack) or (JS.truthy(target.switchFlag))):
		battle.debug("Pursuit damage boost")
		return (JS.getp(move, "basePower") * 2)
	return JS.getp(move, "basePower")

func before_turn_callback(battle: Variant, pokemon: Variant = null, target: Variant = null) -> Variant:
	pokemon.addVolatile("pursuit", pokemon, battle.dex.getActiveMove("pursuit"))
	return null

func on_modify_move(battle: Variant, move: Variant = null, source: Variant = null, target: Variant = null) -> Variant:
	if (((null if JS.nullish(target) else target.beingCalledBack)) or (JS.truthy((null if JS.nullish(target) else target.switchFlag)))):
		JS.setp(move, "accuracy", true)
		JS.setp(move, "tracksTarget", true)
	return null

func condition__on_foe_before_switch_out(battle: Variant, pokemon: Variant = null) -> Variant:
	var source: Variant = JS.getp(battle.effectState, "source")
	battle.debug("Pursuit start")
	if ((((((not (source.isAdjacent(pokemon))) or (not (JS.truthy(source.hp))))) or (((JS.truthy(JS.getp(source.volatiles, "encore"))) and ((not JS.seq(JS.getp(JS.getp(source.volatiles, "encore"), "move"), "pursuit"))))))) or (not (battle.queue.cancelMove(source)))):
		return null
	if not (pokemon.pursuitActivated):
		battle.add("-activate", pokemon, "move: Pursuit")
		pokemon.pursuitActivated = true
	if ((((source.canMegaEvo) or (source.canUltraBurst))) or (source.canTerastallize)):
		var _it1: Variant = JS.iter(battle.queue.entries())
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var _t3: Variant = _it1[_i2]
			var actionIndex: Variant = JS.getp(_t3, 0)
			var action: Variant = JS.getp(_t3, 1)
			_i2 += 1
			if JS.seq(JS.getp(action, "pokemon"), source):
				if (JS.getp(action, "choice") == "megaEvo"):
					battle.actions.runMegaEvo(source)
				elif (JS.getp(action, "choice") == "terastallize"):
					battle.actions.terastallize(source)
				else:
					continue
				JS.splice(battle.queue.list, actionIndex, 1, [])
				break
	pokemon.removeVolatile("destinybond")
	battle.actions.runMove("pursuit", source, source.getLocOf(pokemon), {"sourceEffect": JS.getp(battle.effectState, "sourceEffect")})
	return null
