extends BattleAbility

func on_modify_move(battle: Variant, move: Variant = null) -> Variant:
	JS.setp(move, "tracksTarget", (not (JS.getp(move, "target") == "scripted")))
	return null
