extends BattleAbility

func on_modify_priority(battle: Variant, priority: Variant = null, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((null if JS.nullish(move) else JS.getp(move, "category")) == "Status"):
		JS.setp(move, "pranksterBoosted", true)
		return (priority + 1)
	return null
