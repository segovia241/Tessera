extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if JS.truthy(JS.getp(target.volatiles, "dragoncheer")):
		return false
	if JS.seq((null if JS.nullish(effect) else JS.getp(effect, "id")), "zpower"):
		battle.add("-start", target, "move: Focus Energy", "[zeffect]")
	elif ((JS.truthy(effect)) and (JS.includes(["costar", "imposter", "psychup", "transform"], JS.getp(effect, "id")))):
		battle.add("-start", target, "move: Focus Energy", "[silent]")
	else:
		battle.add("-start", target, "move: Focus Energy")
	return null

func condition__on_modify_crit_ratio(battle: Variant, critRatio: Variant = null) -> Variant:
	return (critRatio + 2)
