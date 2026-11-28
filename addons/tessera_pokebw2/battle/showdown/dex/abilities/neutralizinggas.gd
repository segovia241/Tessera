extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_switch_in(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-ability", pokemon, "Neutralizing Gas")
	JS.setp(pokemon.abilityState, "ending", false)
	var strongWeathers: Variant = ["desolateland", "primordialsea", "deltastream"]
	var _it1: Variant = battle.getAllActive()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var target: Variant = _it1[_i2]
		_i2 += 1
		if target.hasItem("Ability Shield"):
			battle.add("-block", target, "item: Ability Shield")
			continue
		if JS.truthy(JS.getp(target.volatiles, "commanding")):
			continue
		if target.illusion:
			battle.singleEvent("End", battle.dex.abilities.get_("Illusion"), target.abilityState, target, pokemon, "neutralizinggas")
		if JS.truthy(JS.getp(target.volatiles, "slowstart")):
			JS.del(target.volatiles, "slowstart")
			battle.add("-end", target, "Slow Start", "[silent]")
		if JS.includes(strongWeathers, JS.getp(target.getAbility(), "id")):
			battle.singleEvent("End", battle.dex.abilities.get_(JS.getp(target.getAbility(), "id")), target.abilityState, target, pokemon, "neutralizinggas")
	return null

func on_end(battle: Variant, source: Variant = null) -> Variant:
	if JS.getp(source, "transformed"):
		return null
	var _it1: Variant = battle.getAllActive()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		if (((not JS.seq(pokemon, source))) and (pokemon.hasAbility("Neutralizing Gas"))):
			return null
	battle.add("-end", source, "ability: Neutralizing Gas")
	if JS.truthy(JS.getp(JS.getp(source, "abilityState"), "ending")):
		return null
	JS.setp(JS.getp(source, "abilityState"), "ending", true)
	var sortedActive: Variant = battle.getAllActive()
	battle.speedSort(sortedActive)
	var _it3: Variant = sortedActive
	var _i4: Variant = 0
	while _i4 < _it3.size():
		var pokemon_2: Variant = _it3[_i4]
		_i4 += 1
		if (not JS.seq(pokemon_2, source)):
			if JS.truthy(JS.getp(JS.getp(pokemon_2.getAbility(), "flags"), "cantsuppress")):
				continue
			if pokemon_2.hasItem("abilityshield"):
				continue
			battle.singleEvent("Start", pokemon_2.getAbility(), pokemon_2.abilityState, pokemon_2)
			if JS.seq(pokemon_2.ability, "gluttony"):
				JS.setp(pokemon_2.abilityState, "gluttony", false)
	return null
