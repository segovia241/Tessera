extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-singlemove", pokemon, "Glaive Rush", "[silent]")
	return null

func condition__on_accuracy(battle: Variant) -> Variant:
	return true

func condition__on_source_modify_damage(battle: Variant) -> Variant:
	return battle.chainModify(2)

func condition__on_before_move(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.debug("removing Glaive Rush drawback before attack")
	pokemon.removeVolatile("glaiverush")
	return null
