extends BattleAbility

func on_drag_out(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-activate", pokemon, "ability: Suction Cups")
	return JS.NULL
