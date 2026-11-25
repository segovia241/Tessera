extends BattleAbility

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(source.volatiles, "disable")):
		return null
	if ((((not (JS.getp(move, "isMax"))) and (not (JS.truthy(JS.getp(JS.getp(move, "flags"), "futuremove")))))) and ((not JS.seq(JS.getp(move, "id"), "struggle")))):
		if battle.randomChance(3, 10):
			source.addVolatile("disable", JS.getp(battle.effectState, "target"))
	return null
