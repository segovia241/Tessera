extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, target: Variant = null, source: Variant = null, sourceEffect: Variant = null) -> Variant:
	JS.setp(battle.effectState, "stage", 0)
	if JS.seq((null if JS.nullish(sourceEffect) else JS.getp(sourceEffect, "id")), "toxicorb"):
		battle.add("-status", target, "tox", "[from] item: Toxic Orb")
	elif ((null if JS.nullish(sourceEffect) else JS.getp(sourceEffect, "effectType")) == "Ability"):
		battle.add("-status", target, "tox", ("[from] ability: " + JS.getp(sourceEffect, "name")), ("[of] " + JS.string(source)))
	else:
		battle.add("-status", target, "tox")
	return null

func on_switch_in(battle: Variant) -> Variant:
	JS.setp(battle.effectState, "stage", 0)
	return null

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if (JS.to_num(JS.getp(battle.effectState, "stage")) < 15):
		JS.setp(battle.effectState, "stage", JS.to_num(JS.getp(battle.effectState, "stage")) + 1)
	battle.damage((JS.call_fn(battle.clampIntRange, battle, [JS.div(pokemon.baseMaxhp, 16), 1]) * JS.to_num(JS.getp(battle.effectState, "stage"))))
	return null
