extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_foe_after_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((((null if JS.nullish(effect) else JS.getp(effect, "name")) == "Opportunist")) or (((null if JS.nullish(effect) else JS.getp(effect, "name")) == "Mirror Herb"))):
		return null
	if not (JS.truthy(JS.getp(battle.effectState, "boosts"))):
		JS.setp(battle.effectState, "boosts", {})
	var boostPlus: Variant = JS.getp(battle.effectState, "boosts")
	var i: Variant = null
	for _k1: Variant in JS.keys(boost):
		i = _k1
		if (JS.to_num(JS.getp(boost, i)) > 0):
			JS.setp(boostPlus, i, JS.add(((JS.getp(boostPlus, i) if JS.truthy(JS.getp(boostPlus, i)) else 0)), JS.getp(boost, i)))
	return null

func on_any_switch_in(battle: Variant) -> Variant:
	if not (JS.truthy(JS.getp(battle.effectState, "boosts"))):
		return null
	battle.boost(JS.getp(battle.effectState, "boosts"), JS.getp(battle.effectState, "target"))
	JS.del(battle.effectState, "boosts")
	return null

func on_any_after_mega(battle: Variant) -> Variant:
	if not (JS.truthy(JS.getp(battle.effectState, "boosts"))):
		return null
	battle.boost(JS.getp(battle.effectState, "boosts"), JS.getp(battle.effectState, "target"))
	JS.del(battle.effectState, "boosts")
	return null

func on_any_after_terastallization(battle: Variant) -> Variant:
	if not (JS.truthy(JS.getp(battle.effectState, "boosts"))):
		return null
	battle.boost(JS.getp(battle.effectState, "boosts"), JS.getp(battle.effectState, "target"))
	JS.del(battle.effectState, "boosts")
	return null

func on_any_after_move(battle: Variant) -> Variant:
	if not (JS.truthy(JS.getp(battle.effectState, "boosts"))):
		return null
	battle.boost(JS.getp(battle.effectState, "boosts"), JS.getp(battle.effectState, "target"))
	JS.del(battle.effectState, "boosts")
	return null

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.truthy(JS.getp(battle.effectState, "boosts"))):
		return null
	battle.boost(JS.getp(battle.effectState, "boosts"), JS.getp(battle.effectState, "target"))
	JS.del(battle.effectState, "boosts")
	return null

func on_end(battle: Variant) -> Variant:
	JS.del(battle.effectState, "boosts")
	return null
