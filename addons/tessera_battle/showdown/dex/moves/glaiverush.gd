extends BattleMove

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
