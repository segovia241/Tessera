extends BattleAbility

func on_hit_protect(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "contact")):
		JS.setp(target.getMoveHitData(move), "bypassProtect", battle.effect)
		return false
	return null
