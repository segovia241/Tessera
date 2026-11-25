extends BattleMove

func condition__on_side_start(battle: Variant, side: Variant = null) -> Variant:
	battle.add("-sidestart", side, "Spikes")
	JS.setp(battle.effectState, "layers", 1)
	return null

func condition__on_side_restart(battle: Variant, side: Variant = null) -> Variant:
	if (JS.to_num(JS.getp(battle.effectState, "layers")) >= 3):
		return false
	battle.add("-sidestart", side, "Spikes")
	JS.setp(battle.effectState, "layers", JS.to_num(JS.getp(battle.effectState, "layers")) + 1)
	return null

func condition__on_switch_in(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((not (pokemon.isGrounded())) or (pokemon.hasItem("heavydutyboots"))):
		return null
	var damageAmounts: Variant = [0, 3, 4, 6]
	battle.damage(JS.div((JS.to_num(JS.getp(damageAmounts, JS.getp(battle.effectState, "layers"))) * pokemon.maxhp), 24))
	return null
