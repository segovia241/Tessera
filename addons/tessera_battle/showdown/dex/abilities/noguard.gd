extends BattleAbility

func on_any_invulnerability(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((JS.truthy(move)) and (((JS.seq(source, JS.getp(battle.effectState, "target"))) or (JS.seq(target, JS.getp(battle.effectState, "target")))))):
		return 0
	return null

func on_any_accuracy(battle: Variant, accuracy: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((JS.truthy(move)) and (((JS.seq(source, JS.getp(battle.effectState, "target"))) or (JS.seq(target, JS.getp(battle.effectState, "target")))))):
		return true
	return accuracy
