extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.damage(JS.div(pokemon.baseMaxhp, 8))
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((((((((source) and ((not JS.seq(source, target))))) and (not (JS.truthy(source.item))))) and (JS.truthy(move)))) and (battle.checkMoveMakesContact(move, source, target))):
		var barb: Variant = target.takeItem()
		if not (barb):
			return null
		source.setItem(barb)
	return null
