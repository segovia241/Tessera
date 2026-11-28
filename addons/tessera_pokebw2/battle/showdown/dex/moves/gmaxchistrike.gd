extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	var _it1: Variant = source.alliesAndSelf()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		pokemon.addVolatile("gmaxchistrike")
	return null

func condition__on_start(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	JS.setp(battle.effectState, "layers", 1)
	if not (JS.includes(["costar", "imposter", "psychup", "transform"], (null if JS.nullish(effect) else JS.getp(effect, "id")))):
		battle.add("-start", target, "move: G-Max Chi Strike")
	return null

func condition__on_restart(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (JS.to_num(JS.getp(battle.effectState, "layers")) >= 3):
		return false
	JS.setp(battle.effectState, "layers", JS.to_num(JS.getp(battle.effectState, "layers")) + 1)
	if not (JS.includes(["costar", "imposter", "psychup", "transform"], (null if JS.nullish(effect) else JS.getp(effect, "id")))):
		battle.add("-start", target, "move: G-Max Chi Strike")
	return null

func condition__on_modify_crit_ratio(battle: Variant, critRatio: Variant = null) -> Variant:
	return JS.add(critRatio, JS.getp(battle.effectState, "layers"))
