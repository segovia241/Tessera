extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, source: Variant = null) -> Variant:
	if JS.truthy(JS.getp(source.volatiles, "substitute")):
		battle.add("-fail", source, "move: Substitute")
		return battle.NOT_FAIL
	if (((JS.to_num(source.hp) <= JS.div(source.maxhp, 4))) or (JS.seq(source.maxhp, 1))):
		battle.add("-fail", source, "move: Substitute", "[weak]")
		return battle.NOT_FAIL
	return null

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	battle.directDamage(JS.div(target.maxhp, 4))
	return null

func condition__on_start(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if JS.seq((null if JS.nullish(effect) else JS.getp(effect, "id")), "shedtail"):
		battle.add("-start", target, "Substitute", "[from] move: Shed Tail")
	else:
		battle.add("-start", target, "Substitute")
	JS.setp(battle.effectState, "hp", JS.floor_(JS.div(target.maxhp, 4)))
	if JS.truthy(JS.getp(target.volatiles, "partiallytrapped")):
		battle.add("-end", target, JS.getp(JS.getp(target.volatiles, "partiallytrapped"), "sourceEffect"), "[partiallytrapped]", "[silent]")
		JS.del(target.volatiles, "partiallytrapped")
	return null

func condition__on_try_primary_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((((JS.seq(target, source)) or (JS.truthy(JS.getp(JS.getp(move, "flags"), "bypasssub"))))) or (JS.getp(move, "infiltrates"))):
		return null
	var damage: Variant = battle.actions.getDamage(source, target, move)
	if ((not (JS.truthy(damage))) and ((not JS.seq(damage, 0)))):
		battle.add("-fail", source)
		battle.attrLastMove("[still]")
		return JS.NULL
	if (damage > JS.to_num(JS.getp(JS.getp(target.volatiles, "substitute"), "hp"))):
		damage = JS.getp(JS.getp(target.volatiles, "substitute"), "hp")
	JS.setp(JS.getp(target.volatiles, "substitute"), "hp", JS.to_num(JS.getp(JS.getp(target.volatiles, "substitute"), "hp")) - damage)
	source.lastDamage = damage
	if (JS.to_num(JS.getp(JS.getp(target.volatiles, "substitute"), "hp")) <= 0):
		if JS.getp(move, "ohko"):
			battle.add("-ohko")
		target.removeVolatile("substitute")
	else:
		battle.add("-activate", target, "move: Substitute", "[damage]")
	if JS.truthy(damage):
		battle.actions.applyRecoilDamage(damage, move, source)
	if JS.truthy(JS.getp(move, "drain")):
		battle.heal(JS.ceil_(JS.div((damage * JS.to_num(JS.getp(JS.getp(move, "drain"), 0))), JS.getp(JS.getp(move, "drain"), 1))), source, target, "drain")
	battle.singleEvent("AfterSubDamage", move, JS.NULL, target, source, move, damage)
	battle.runEvent("AfterSubDamage", target, source, move, damage)
	return battle.HIT_SUBSTITUTE

func condition__on_end(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-end", target, "Substitute")
	return null
