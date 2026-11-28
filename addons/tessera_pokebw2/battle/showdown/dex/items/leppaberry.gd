extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.truthy(pokemon.hp)):
		return null
	var _f1: Variant = func(move: Variant = null) -> Variant:
		return JS.seq(JS.getp(move, "pp"), 0)
	if JS.some(pokemon.moveSlots, _f1):
		pokemon.eatItem()
	return null

func on_eat(battle: Variant, pokemon: Variant = null) -> Variant:
	var _f1: Variant = func(move: Variant = null) -> Variant:
		return JS.seq(JS.getp(move, "pp"), 0)
	var _t2: Variant = JS.find(pokemon.moveSlots, _f1)
	var _f3: Variant = func(move_2: Variant = null) -> Variant:
		return (JS.to_num(JS.getp(move_2, "pp")) < JS.to_num(JS.getp(move_2, "maxpp")))
	var moveSlot: Variant = (_t2 if JS.truthy(_t2) else JS.find(pokemon.moveSlots, _f3))
	if not (JS.truthy(moveSlot)):
		return null
	var addedPP: Variant = (20 if pokemon.hasAbility("ripen") else 10)
	JS.setp(moveSlot, "pp", JS.min_((JS.getp(moveSlot, "pp") + addedPP), JS.getp(moveSlot, "maxpp")))
	battle.add("-activate", pokemon, "item: Leppa Berry", JS.getp(moveSlot, "move"), "[consumed]")
	return null
