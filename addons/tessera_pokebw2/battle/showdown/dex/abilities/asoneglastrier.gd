extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.truthy(JS.getp(battle.effectState, "unnerved")):
		return null
	battle.add("-ability", pokemon, "As One")
	battle.add("-ability", pokemon, "Unnerve")
	JS.setp(battle.effectState, "unnerved", true)
	return null

func on_end(battle: Variant) -> Variant:
	JS.setp(battle.effectState, "unnerved", false)
	return null

func on_foe_try_eat_item(battle: Variant) -> Variant:
	return (not JS.truthy(JS.getp(battle.effectState, "unnerved")))

func on_source_after_faint(battle: Variant, length: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Move"):
		battle.boost({"atk": length}, source, source, battle.dex.abilities.get_("chillingneigh"))
	return null
