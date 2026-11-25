extends BattleCondition

func on_start(battle: Variant, target: Variant = null, source: Variant = null, sourceEffect: Variant = null) -> Variant:
	JS.setp(battle.effectState, "sourceEffect", sourceEffect)
	battle.add("-activate", source, "healreplacement")
	return null

func on_switch_in(battle: Variant, target: Variant = null) -> Variant:
	if not (target.fainted):
		target.heal(target.maxhp)
		battle.add("-heal", target, target.getHealth, ("[from] move: " + JS.string(JS.getp(battle.effectState, "sourceEffect"))), "[zeffect]")
		target.side.removeSlotCondition(target, "healreplacement")
	return null
