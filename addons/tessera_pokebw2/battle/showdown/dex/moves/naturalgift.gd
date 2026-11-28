extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if pokemon.ignoringItem():
		return null
	var item: Variant = pokemon.getItem()
	if not (JS.truthy(JS.getp(item, "naturalGift"))):
		return null
	JS.setp(move, "type", JS.getp(JS.getp(item, "naturalGift"), "type"))
	return null

func on_prepare_hit(battle: Variant, target: Variant = null, pokemon: Variant = null, move: Variant = null) -> Variant:
	if pokemon.ignoringItem():
		return false
	var item: Variant = pokemon.getItem()
	if not (JS.truthy(JS.getp(item, "naturalGift"))):
		return false
	JS.setp(move, "basePower", JS.getp(JS.getp(item, "naturalGift"), "basePower"))
	battle.debug(("BP: " + JS.string(JS.getp(move, "basePower"))))
	pokemon.setItem("")
	pokemon.lastItem = JS.getp(item, "id")
	pokemon.usedItemThisTurn = true
	battle.runEvent("AfterUseItem", pokemon, JS.NULL, JS.NULL, item)
	return null
