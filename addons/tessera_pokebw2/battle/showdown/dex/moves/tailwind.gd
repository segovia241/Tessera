extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__duration_callback(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasAbility("persistent")):
		battle.add("-activate", source, "ability: Persistent", "[move] Tailwind")
		return 6
	return 4

func condition__on_side_start(battle: Variant, side: Variant = null, source: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasAbility("persistent")):
		battle.add("-sidestart", side, "move: Tailwind", "[persistent]")
	else:
		battle.add("-sidestart", side, "move: Tailwind")
	return null

func condition__on_modify_spe(battle: Variant, spe: Variant = null, pokemon: Variant = null) -> Variant:
	return battle.chainModify(2)

func condition__on_side_end(battle: Variant, side: Variant = null) -> Variant:
	battle.add("-sideend", side, "move: Tailwind")
	return null
