extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((not JS.seq(target, source))) and ((JS.getp(move, "type") == "Fire"))):
		JS.setp(move, "accuracy", true)
		if not (JS.truthy(target.addVolatile("flashfire"))):
			battle.add("-immune", target, "[from] ability: Flash Fire")
		return JS.NULL
	return null

func on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.call_method(pokemon, "removeVolatile", ["flashfire"])
	return null

func condition__on_start(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-start", target, "ability: Flash Fire")
	return null

func condition__on_modify_atk(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "type") == "Fire")) and (attacker.hasAbility("flashfire"))):
		battle.debug("Flash Fire boost")
		return battle.chainModify(1.5)
	return null

func condition__on_modify_sp_a(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "type") == "Fire")) and (attacker.hasAbility("flashfire"))):
		battle.debug("Flash Fire boost")
		return battle.chainModify(1.5)
	return null

func condition__on_end(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-end", target, "ability: Flash Fire", "[silent]")
	return null
