extends BattleMove

func on_try(battle: Variant, source: Variant = null, target: Variant = null) -> Variant:
	return (not not (JS.truthy(target.item)))

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	battle.add("-activate", target, "move: Poltergeist", JS.getp(battle.dex.items.get_(target.item), "name"))
	return null
