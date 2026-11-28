extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func fling__effect(battle: Variant, pokemon: Variant = null) -> Variant:
	var activate: Variant = false
	var boosts: Variant = {}
	var i: Variant = null
	for _k1: Variant in JS.keys(pokemon.boosts):
		i = _k1
		if (JS.to_num(JS.getp(pokemon.boosts, i)) < 0):
			activate = true
			JS.setp(boosts, i, 0)
	if activate:
		pokemon.setBoost(boosts)
		battle.add("-clearnegativeboost", pokemon, "[silent]")
	return null

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.setp(battle.effectState, "boosts", {})
	var ready: Variant = false
	var i: Variant = null
	for _k1: Variant in JS.keys(pokemon.boosts):
		i = _k1
		if (JS.to_num(JS.getp(pokemon.boosts, i)) < 0):
			ready = true
			JS.setp(JS.getp(battle.effectState, "boosts"), i, 0)
	if ready:
		JS.call_method((JS.getp(battle.effectState, "target")), "useItem", [])
	JS.del(battle.effectState, "boosts")
	return null

func on_any_switch_in(battle: Variant) -> Variant:
	JS.call_fn((JS.getp((battle.effect), "onStart")), battle, [JS.getp(battle.effectState, "target")])
	return null

func on_any_after_mega(battle: Variant) -> Variant:
	JS.call_fn((JS.getp((battle.effect), "onStart")), battle, [JS.getp(battle.effectState, "target")])
	return null

func on_any_after_move(battle: Variant) -> Variant:
	JS.call_fn((JS.getp((battle.effect), "onStart")), battle, [JS.getp(battle.effectState, "target")])
	return null

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.call_fn((JS.getp((battle.effect), "onStart")), battle, [pokemon])
	return null

func on_use(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.setBoost(JS.getp(battle.effectState, "boosts"))
	battle.add("-clearnegativeboost", pokemon, "[silent]")
	return null
