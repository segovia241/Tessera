extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_move(battle: Variant, move: Variant = null, source: Variant = null) -> Variant:
	if not (JS.truthy(JS.getp(source.volatiles, "skydrop"))):
		JS.setp(move, "accuracy", true)
		JS.del(JS.getp(move, "flags"), "contact")
	return null

func on_move_fail(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if JS.seq((null if JS.nullish(JS.getp(source.volatiles, "twoturnmove")) else JS.getp(JS.getp(source.volatiles, "twoturnmove"), "duration")), 1):
		source.removeVolatile("skydrop")
		source.removeVolatile("twoturnmove")
		if JS.seq(target, JS.getp(battle.effectState, "target")):
			battle.add("-end", target, "Sky Drop", "[interrupt]")
	return null

func on_try(battle: Variant, source: Variant = null, target: Variant = null) -> Variant:
	return (not target.fainted)

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if source.removeVolatile(JS.getp(move, "id")):
		if (not JS.seq(target, JS.getp(JS.getp(source.volatiles, "twoturnmove"), "source"))):
			return false
		if target.hasType("Flying"):
			battle.add("-immune", target)
			return JS.NULL
	else:
		if ((JS.truthy(JS.getp(target.volatiles, "substitute"))) or (target.isAlly(source))):
			return false
		if (target.getWeight() >= 2000):
			battle.add("-fail", target, "move: Sky Drop", "[heavy]")
			return JS.NULL
		battle.add("-prepare", source, JS.getp(move, "name"), target)
		source.addVolatile("twoturnmove", target)
		return JS.NULL
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if JS.truthy(target.hp):
		battle.add("-end", target, "Sky Drop")
	return null

func condition__on_any_drag_out(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((JS.seq(pokemon, JS.getp(battle.effectState, "target"))) or (JS.seq(pokemon, JS.getp(battle.effectState, "source")))):
		return false
	return null

func condition__on_foe_trap_pokemon(battle: Variant, defender: Variant = null) -> Variant:
	if (not JS.seq(defender, JS.getp(battle.effectState, "source"))):
		return null
	defender.trapped = true
	return null

func condition__on_foe_before_move(battle: Variant, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if JS.seq(attacker, JS.getp(battle.effectState, "source")):
		attacker.activeMoveActions = JS.to_num(attacker.activeMoveActions) - 1
		battle.debug("Sky drop nullifying.")
		return JS.NULL
	return null

func condition__on_redirect_target(battle: Variant, target: Variant = null, source: Variant = null, source2: Variant = null) -> Variant:
	if (not JS.seq(source, JS.getp(battle.effectState, "target"))):
		return null
	if JS.truthy(JS.getp(JS.getp(battle.effectState, "source"), "fainted")):
		return null
	return JS.getp(battle.effectState, "source")

func condition__on_any_invulnerability(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((not JS.seq(target, JS.getp(battle.effectState, "target")))) and ((not JS.seq(target, JS.getp(battle.effectState, "source"))))):
		return null
	if ((JS.seq(source, JS.getp(battle.effectState, "target"))) and (JS.seq(target, JS.getp(battle.effectState, "source")))):
		return null
	if JS.includes(["gust", "twister", "skyuppercut", "thunder", "hurricane", "smackdown", "thousandarrows"], JS.getp(move, "id")):
		return null
	return false

func condition__on_any_base_power(battle: Variant, basePower: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((not JS.seq(target, JS.getp(battle.effectState, "target")))) and ((not JS.seq(target, JS.getp(battle.effectState, "source"))))):
		return null
	if ((JS.seq(source, JS.getp(battle.effectState, "target"))) and (JS.seq(target, JS.getp(battle.effectState, "source")))):
		return null
	if ((JS.seq(JS.getp(move, "id"), "gust")) or (JS.seq(JS.getp(move, "id"), "twister"))):
		battle.debug("BP doubled on midair target")
		return battle.chainModify(2)
	return null

func condition__on_faint(battle: Variant, target: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(target.volatiles, "skydrop"))) and (JS.truthy(JS.getp(JS.getp(target.volatiles, "twoturnmove"), "source")))):
		battle.add("-end", JS.getp(JS.getp(target.volatiles, "twoturnmove"), "source"), "Sky Drop", "[interrupt]")
	return null
