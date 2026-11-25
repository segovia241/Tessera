extends BattleMove

func on_after_move_secondary_self(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((((not (target)) or (target.fainted))) or ((JS.to_num(target.hp) <= 0))):
		battle.boost({"atk": 3}, pokemon, pokemon, move)
	return null
