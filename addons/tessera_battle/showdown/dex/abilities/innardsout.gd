extends BattleAbility

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if not (JS.truthy(target.hp)):
		if not (JS.getp(move, "smartTarget")):
			damage = damage + JS.to_num(JS.getp(move, "totalDamage"))
		battle.damage(target.getUndynamaxedHP(damage), source, target)
	return null
