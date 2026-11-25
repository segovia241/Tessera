extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.truthy(target.status)) or (target.hasAbility("comatose"))):
		battle.debug("BP doubled from status condition")
		return (JS.getp(move, "basePower") * 2)
	return JS.getp(move, "basePower")
