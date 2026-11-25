extends BattleAbility

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((not JS.seq(target, source))) and (JS.truthy(JS.getp(JS.getp(move, "flags"), "sound")))):
		battle.add("-immune", target, "[from] ability: Soundproof")
		return JS.NULL
	return null

func on_ally_try_hit_side(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "sound")):
		battle.add("-immune", JS.getp(battle.effectState, "target"), "[from] ability: Soundproof")
	return null
