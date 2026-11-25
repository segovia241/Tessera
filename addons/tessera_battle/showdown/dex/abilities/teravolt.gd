extends BattleAbility

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-ability", pokemon, "Teravolt")
	return null

func on_modify_move(battle: Variant, move: Variant = null) -> Variant:
	JS.setp(move, "ignoreAbility", true)
	return null
