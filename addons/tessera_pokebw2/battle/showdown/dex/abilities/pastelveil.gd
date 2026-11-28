extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	var _it1: Variant = pokemon.alliesAndSelf()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var ally: Variant = _it1[_i2]
		_i2 += 1
		if JS.includes(["psn", "tox"], ally.status):
			battle.add("-activate", pokemon, "ability: Pastel Veil")
			ally.cureStatus()
	return null

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.includes(["psn", "tox"], pokemon.status):
		battle.add("-activate", pokemon, "ability: Pastel Veil")
		pokemon.cureStatus()
	return null

func on_any_switch_in(battle: Variant) -> Variant:
	JS.call_fn((JS.getp((battle.effect), "onStart")), battle, [JS.getp(battle.effectState, "target")])
	return null

func on_set_status(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if not (JS.includes(["psn", "tox"], JS.getp(status, "id"))):
		return null
	if (null if JS.nullish((effect)) else JS.getp((effect), "status")):
		battle.add("-immune", target, "[from] ability: Pastel Veil")
	return false

func on_ally_set_status(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if not (JS.includes(["psn", "tox"], JS.getp(status, "id"))):
		return null
	if (null if JS.nullish((effect)) else JS.getp((effect), "status")):
		var effectHolder: Variant = JS.getp(battle.effectState, "target")
		battle.add("-block", target, "ability: Pastel Veil", ("[of] " + JS.string(effectHolder)))
	return false
