extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, target: Variant = null, source: Variant = null, sourceEffect: Variant = null) -> Variant:
	if ((null if JS.nullish(sourceEffect) else JS.getp(sourceEffect, "effectType")) == "Ability"):
		battle.add("-status", target, "slp", ("[from] ability: " + JS.getp(sourceEffect, "name")), ("[of] " + JS.string(source)))
	elif ((null if JS.nullish(sourceEffect) else JS.getp(sourceEffect, "effectType")) == "Move"):
		battle.add("-status", target, "slp", ("[from] move: " + JS.getp(sourceEffect, "name")))
	else:
		battle.add("-status", target, "slp")
	JS.setp(battle.effectState, "startTime", battle.random(2, 5))
	JS.setp(battle.effectState, "time", JS.getp(battle.effectState, "startTime"))
	if target.removeVolatile("nightmare"):
		battle.add("-end", target, "Nightmare", "[silent]")
	return null

func on_before_move(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if pokemon.hasAbility("earlybird"):
		JS.setp(pokemon.statusState, "time", JS.to_num(JS.getp(pokemon.statusState, "time")) - 1)
	JS.setp(pokemon.statusState, "time", JS.to_num(JS.getp(pokemon.statusState, "time")) - 1)
	if (JS.to_num(JS.getp(pokemon.statusState, "time")) <= 0):
		pokemon.cureStatus()
		return null
	battle.add("cant", pokemon, "slp")
	if JS.getp(move, "sleepUsable"):
		return null
	return false
