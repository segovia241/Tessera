extends BattleMove

func condition__on_field_start(battle: Variant, target: Variant = null, source: Variant = null, sourceEffect: Variant = null) -> Variant:
	battle.add("-fieldactivate", "move: Ion Deluge")
	battle.hint(("Normal-type moves become Electric-type after using " + JS.string(sourceEffect) + "."))
	return null

func condition__on_modify_type(battle: Variant, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Normal"):
		JS.setp(move, "type", "Electric")
		battle.debug((JS.getp(move, "name") + "'s type changed to Electric"))
	return null
