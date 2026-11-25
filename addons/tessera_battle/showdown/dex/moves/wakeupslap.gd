extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.seq(target.status, "slp")) or (target.hasAbility("comatose"))):
		battle.debug("BP doubled on sleeping target")
		return (JS.getp(move, "basePower") * 2)
	return JS.getp(move, "basePower")

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if JS.seq(target.status, "slp"):
		target.cureStatus()
	return null
