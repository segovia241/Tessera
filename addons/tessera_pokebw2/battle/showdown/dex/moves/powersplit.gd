extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var newatk: Variant = JS.floor_(JS.div(((JS.getp(target.storedStats, "atk") + JS.getp(source.storedStats, "atk"))), 2))
	JS.setp(target.storedStats, "atk", newatk)
	JS.setp(source.storedStats, "atk", newatk)
	var newspa: Variant = JS.floor_(JS.div(((JS.getp(target.storedStats, "spa") + JS.getp(source.storedStats, "spa"))), 2))
	JS.setp(target.storedStats, "spa", newspa)
	JS.setp(source.storedStats, "spa", newspa)
	battle.add("-activate", source, "move: Power Split", ("[of] " + JS.string(target)))
	return null
