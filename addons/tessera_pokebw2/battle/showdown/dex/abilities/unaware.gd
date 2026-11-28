extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_any_modify_boost(battle: Variant, boosts: Variant = null, pokemon: Variant = null) -> Variant:
	var unawareUser: Variant = JS.getp(battle.effectState, "target")
	if JS.seq(unawareUser, pokemon):
		return null
	if ((JS.seq(unawareUser, battle.activePokemon)) and (JS.seq(pokemon, battle.activeTarget))):
		JS.setp(boosts, "def", 0)
		JS.setp(boosts, "spd", 0)
		JS.setp(boosts, "evasion", 0)
	if ((JS.seq(pokemon, battle.activePokemon)) and (JS.seq(unawareUser, battle.activeTarget))):
		JS.setp(boosts, "atk", 0)
		JS.setp(boosts, "def", 0)
		JS.setp(boosts, "spa", 0)
		JS.setp(boosts, "accuracy", 0)
	return null
