extends BattleAbility

func on_modify_accuracy(battle: Variant, accuracy: Variant = null, target: Variant = null) -> Variant:
	if (not (JS.type_of(accuracy) == "number")):
		return null
	if JS.truthy((null if JS.nullish(target) else JS.getp(target.volatiles, "confusion"))):
		battle.debug("Tangled Feet - decreasing accuracy")
		return battle.chainModify(0.5)
	return null
