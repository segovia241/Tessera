extends BattleAbility

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-ability", pokemon, "Aura Break")
	return null

func on_any_try_primary_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((JS.seq(target, source)) or ((JS.getp(move, "category") == "Status"))):
		return null
	JS.setp(move, "hasAuraBreak", true)
	return null
