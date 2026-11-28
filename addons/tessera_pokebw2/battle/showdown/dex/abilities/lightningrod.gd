extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((not JS.seq(target, source))) and ((JS.getp(move, "type") == "Electric"))):
		if not (JS.truthy(battle.boost({"spa": 1}))):
			battle.add("-immune", target, "[from] ability: Lightning Rod")
		return JS.NULL
	return null

func on_any_redirect_target(battle: Variant, target: Variant = null, source: Variant = null, source2: Variant = null, move: Variant = null) -> Variant:
	if (((not (JS.getp(move, "type") == "Electric"))) or (JS.truthy(JS.getp(JS.getp(move, "flags"), "pledgecombo")))):
		return null
	var redirectTarget: Variant = ("normal" if JS.includes(["randomNormal", "adjacentFoe"], JS.getp(move, "target")) else JS.getp(move, "target"))
	if battle.validTarget(JS.getp(battle.effectState, "target"), source, redirectTarget):
		if JS.getp(move, "smartTarget"):
			JS.setp(move, "smartTarget", false)
		if (not JS.seq(JS.getp(battle.effectState, "target"), target)):
			battle.add("-activate", JS.getp(battle.effectState, "target"), "ability: Lightning Rod")
		return JS.getp(battle.effectState, "target")
	return null
