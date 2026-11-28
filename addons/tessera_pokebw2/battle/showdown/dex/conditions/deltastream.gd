extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_effectiveness(battle: Variant, typeMod: Variant = null, target: Variant = null, type: Variant = null, move: Variant = null) -> Variant:
	if ((((((((null if JS.nullish(move) else JS.getp(move, "effectType")) == "Move")) and ((not (JS.getp(move, "category") == "Status"))))) and ((type == "Flying")))) and ((typeMod > 0))):
		battle.add("-fieldactivate", "Delta Stream")
		return 0
	return null

func on_field_start(battle: Variant, field: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	battle.add("-weather", "DeltaStream", ("[from] ability: " + JS.getp(effect, "name")), ("[of] " + JS.string(source)))
	return null

func on_field_residual(battle: Variant) -> Variant:
	battle.add("-weather", "DeltaStream", "[upkeep]")
	battle.eachEvent("Weather")
	return null

func on_field_end(battle: Variant) -> Variant:
	battle.add("-weather", "none")
	return null
