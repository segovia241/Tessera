extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var newdef: Variant = JS.floor_(JS.div(((JS.getp(target.storedStats, "def") + JS.getp(source.storedStats, "def"))), 2))
	JS.setp(target.storedStats, "def", newdef)
	JS.setp(source.storedStats, "def", newdef)
	var newspd: Variant = JS.floor_(JS.div(((JS.getp(target.storedStats, "spd") + JS.getp(source.storedStats, "spd"))), 2))
	JS.setp(target.storedStats, "spd", newspd)
	JS.setp(source.storedStats, "spd", newspd)
	battle.add("-activate", source, "move: Guard Split", ("[of] " + JS.string(target)))
	return null
