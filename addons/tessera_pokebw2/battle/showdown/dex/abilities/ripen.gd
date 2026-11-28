extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_heal(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if not (JS.truthy(effect)):
		return null
	if (((JS.getp(effect, "name") == "Berry Juice")) or ((JS.getp(effect, "name") == "Leftovers"))):
		battle.add("-activate", target, "ability: Ripen")
	if JS.getp((effect), "isBerry"):
		return battle.chainModify(2)
	return null

func on_change_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((JS.truthy(effect)) and (JS.getp((effect), "isBerry"))):
		var b: Variant = null
		for _k1: Variant in JS.keys(boost):
			b = _k1
			JS.setp(boost, b, JS.to_num(JS.getp(boost, b)) * 2)
	return null

func on_source_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(target.abilityState, "berryWeaken")):
		JS.setp(target.abilityState, "berryWeaken", false)
		return battle.chainModify(0.5)
	return null

func on_try_eat_item(battle: Variant, item: Variant = null, pokemon: Variant = null) -> Variant:
	battle.add("-activate", pokemon, "ability: Ripen")
	return null

func on_eat_item(battle: Variant, item: Variant = null, pokemon: Variant = null) -> Variant:
	var weakenBerries: Variant = ["Babiri Berry", "Charti Berry", "Chilan Berry", "Chople Berry", "Coba Berry", "Colbur Berry", "Haban Berry", "Kasib Berry", "Kebia Berry", "Occa Berry", "Passho Berry", "Payapa Berry", "Rindo Berry", "Roseli Berry", "Shuca Berry", "Tanga Berry", "Wacan Berry", "Yache Berry"]
	JS.setp(pokemon.abilityState, "berryWeaken", JS.includes(weakenBerries, JS.getp(item, "name")))
	return null
