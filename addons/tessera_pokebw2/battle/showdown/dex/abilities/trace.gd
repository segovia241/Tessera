extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.setp(battle.effectState, "seek", true)
	var _f1: Variant = func(foeActive: Variant = null) -> Variant:
		return JS.seq(foeActive.ability, "noability")
	if JS.some(pokemon.adjacentFoes(), _f1):
		JS.setp(battle.effectState, "seek", false)
	if pokemon.hasItem("Ability Shield"):
		battle.add("-block", pokemon, "item: Ability Shield")
		JS.setp(battle.effectState, "seek", false)
	if JS.truthy(JS.getp(battle.effectState, "seek")):
		battle.singleEvent("Update", battle.effect, battle.effectState, pokemon)
	return null

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.truthy(JS.getp(battle.effectState, "seek"))):
		return null
	var _f1: Variant = func(target: Variant = null) -> Variant:
		return ((not (JS.truthy(JS.getp(JS.getp(target.getAbility(), "flags"), "notrace")))) and ((not JS.seq(target.ability, "noability"))))
	var possibleTargets: Variant = JS.filter(pokemon.adjacentFoes(), _f1)
	if not (JS.truthy(possibleTargets.size())):
		return null
	var target_2: Variant = battle.sample(possibleTargets)
	var ability: Variant = target_2.getAbility()
	pokemon.setAbility(ability, target_2)
	return null
