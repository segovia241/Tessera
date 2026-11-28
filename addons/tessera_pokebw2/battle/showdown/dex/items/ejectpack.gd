extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_boost(battle: Variant, boost: Variant = null, pokemon: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(battle.effectState, "eject"))) or (JS.seq((null if JS.nullish(battle.activeMove) else JS.getp(battle.activeMove, "id")), "partingshot"))):
		return null
	var i: Variant = null
	for _k1: Variant in JS.keys(boost):
		i = _k1
		if (JS.to_num(JS.getp(boost, i)) < 0):
			JS.setp(battle.effectState, "eject", true)
			break
	return null

func on_any_switch_in(battle: Variant) -> Variant:
	if not (JS.truthy(JS.getp(battle.effectState, "eject"))):
		return null
	JS.call_method((JS.getp(battle.effectState, "target")), "useItem", [])
	JS.del(battle.effectState, "eject")
	return null

func on_any_after_mega(battle: Variant) -> Variant:
	if not (JS.truthy(JS.getp(battle.effectState, "eject"))):
		return null
	JS.call_method((JS.getp(battle.effectState, "target")), "useItem", [])
	JS.del(battle.effectState, "eject")
	return null

func on_any_after_move(battle: Variant) -> Variant:
	if not (JS.truthy(JS.getp(battle.effectState, "eject"))):
		return null
	JS.call_method((JS.getp(battle.effectState, "target")), "useItem", [])
	JS.del(battle.effectState, "eject")
	return null

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.truthy(JS.getp(battle.effectState, "eject"))):
		return null
	JS.call_method((JS.getp(battle.effectState, "target")), "useItem", [])
	JS.del(battle.effectState, "eject")
	return null

func on_use_item(battle: Variant, item: Variant = null, pokemon: Variant = null) -> Variant:
	if not (JS.truthy(battle.canSwitch(pokemon.side))):
		return false
	if ((JS.truthy(JS.getp(pokemon.volatiles, "commanding"))) or (JS.truthy(JS.getp(pokemon.volatiles, "commanded")))):
		return false
	var _it1: Variant = battle.getAllActive()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var active: Variant = _it1[_i2]
		_i2 += 1
		if JS.seq(active.switchFlag, true):
			return false
	return true

func on_use(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.switchFlag = true
	return null

func on_end(battle: Variant) -> Variant:
	JS.del(battle.effectState, "eject")
	return null
