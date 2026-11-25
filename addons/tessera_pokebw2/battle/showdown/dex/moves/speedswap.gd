extends BattleMove

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var targetSpe: Variant = JS.getp(target.storedStats, "spe")
	JS.setp(target.storedStats, "spe", JS.getp(source.storedStats, "spe"))
	JS.setp(source.storedStats, "spe", targetSpe)
	battle.add("-activate", source, "move: Speed Swap", ("[of] " + JS.string(target)))
	return null
