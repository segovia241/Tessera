extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((((JS.seq(target, source)) or ((JS.getp(move, "category") == "Status")))) or (JS.seq(JS.getp(move, "id"), "struggle"))):
		return null
	if ((JS.seq(JS.getp(move, "id"), "skydrop")) and (not (JS.truthy(JS.getp(source.volatiles, "skydrop"))))):
		return null
	battle.debug(("Wonder Guard immunity: " + JS.string(JS.getp(move, "id"))))
	if (((target.runEffectiveness(move) <= 0)) or (not (target.runImmunity(move)))):
		if JS.getp(move, "smartTarget"):
			JS.setp(move, "smartTarget", false)
		else:
			battle.add("-immune", target, "[from] ability: Wonder Guard")
		return JS.NULL
	return null
