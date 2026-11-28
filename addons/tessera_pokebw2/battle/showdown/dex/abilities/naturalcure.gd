extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_check_show(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.seq(pokemon.side.active.size(), 1):
		return null
	if ((JS.seq(pokemon.showCure, true)) or (JS.seq(pokemon.showCure, false))):
		return null
	var cureList: Variant = []
	var noCureCount: Variant = 0
	var _it1: Variant = pokemon.side.active
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var curPoke: Variant = _it1[_i2]
		_i2 += 1
		if not (JS.truthy((null if JS.nullish(curPoke) else curPoke.status))):
			continue
		if curPoke.showCure:
			continue
		var species: Variant = curPoke.species
		if not (JS.includes(JS.values(JS.getp(species, "abilities")), "Natural Cure")):
			continue
		if ((not (JS.getp(JS.getp(species, "abilities"), "1"))) and (not (JS.getp(JS.getp(species, "abilities"), "H")))):
			continue
		if (((not JS.seq(curPoke, pokemon))) and (not (JS.truthy(battle.queue.willSwitch(curPoke))))):
			continue
		if curPoke.hasAbility("naturalcure"):
			cureList.append(curPoke)
		else:
			noCureCount = noCureCount + 1
	if ((not (JS.truthy(cureList.size()))) or (not (JS.truthy(noCureCount)))):
		var _it3: Variant = cureList
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var pkmn: Variant = _it3[_i4]
			_i4 += 1
			pkmn.showCure = true
	else:
		battle.add("-message", ("(" + JS.string(cureList.size()) + " of " + pokemon.side.name + "'s pokemon " + ("was" if JS.seq(cureList.size(), 1) else "were") + " cured by Natural Cure.)"))
		var _it5: Variant = cureList
		var _i6: Variant = 0
		while _i6 < _it5.size():
			var pkmn_2: Variant = _it5[_i6]
			_i6 += 1
			pkmn_2.showCure = false
	return null

func on_switch_out(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.truthy(pokemon.status)):
		return null
	if (pokemon.showCure == null):
		pokemon.showCure = true
	if pokemon.showCure:
		battle.add("-curestatus", pokemon, pokemon.status, "[from] ability: Natural Cure", "[silent]")
	pokemon.clearStatus()
	if not (pokemon.showCure):
		pokemon.showCure = null
	return null
