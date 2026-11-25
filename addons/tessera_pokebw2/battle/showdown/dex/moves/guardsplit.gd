extends BattleMove

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var newdef: Variant = JS.floor_(JS.div(((JS.getp(target.storedStats, "def") + JS.getp(source.storedStats, "def"))), 2))
	JS.setp(target.storedStats, "def", newdef)
	JS.setp(source.storedStats, "def", newdef)
	var newspd: Variant = JS.floor_(JS.div(((JS.getp(target.storedStats, "spd") + JS.getp(source.storedStats, "spd"))), 2))
	JS.setp(target.storedStats, "spd", newspd)
	JS.setp(source.storedStats, "spd", newspd)
	battle.add("-activate", source, "move: Guard Split", ("[of] " + JS.string(target)))
	return null
