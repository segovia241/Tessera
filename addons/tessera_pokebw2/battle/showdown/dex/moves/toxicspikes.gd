extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_side_start(battle: Variant, side: Variant = null) -> Variant:
	battle.add("-sidestart", side, "move: Toxic Spikes")
	JS.setp(battle.effectState, "layers", 1)
	return null

func condition__on_side_restart(battle: Variant, side: Variant = null) -> Variant:
	if (JS.to_num(JS.getp(battle.effectState, "layers")) >= 2):
		return false
	battle.add("-sidestart", side, "move: Toxic Spikes")
	JS.setp(battle.effectState, "layers", JS.to_num(JS.getp(battle.effectState, "layers")) + 1)
	return null

func condition__on_switch_in(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (pokemon.isGrounded()):
		return null
	if pokemon.hasType("Poison"):
		battle.add("-sideend", pokemon.side, "move: Toxic Spikes", ("[of] " + JS.string(pokemon)))
		pokemon.side.removeSideCondition("toxicspikes")
	elif ((pokemon.hasType("Steel")) or (pokemon.hasItem("heavydutyboots"))):
		pass
	elif (JS.to_num(JS.getp(battle.effectState, "layers")) >= 2):
		pokemon.trySetStatus("tox", JS.getp(pokemon.side.foe.active, 0))
	else:
		pokemon.trySetStatus("psn", JS.getp(pokemon.side.foe.active, 0))
	return null
