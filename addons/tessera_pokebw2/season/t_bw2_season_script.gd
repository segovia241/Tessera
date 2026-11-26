class_name TBw2SeasonScript
extends RefCounted
## The season's script commands, with NoomEngine's arguments (`nova_script/runtime/pks_commands.gd`,
## after B2W2's `Scrcmd_GameState_RTCGetSeason` and `Scrcmd_Fade_CallSeasonBanner`):
## `getseason([VAR])` puts the world's season (0 spring .. 3 winter) in VAR (VAR_RESULT),
## `setseason(SEASON_X)` makes it the world's season at once, without a banner (the next warp to a
## seasonal map shows the way back to the clock's), `resetseason` goes back to the clock's season,
## and `seasonbanner` shows the banner of the world's season and waits until it ends.

const CONSTANTS: Dictionary[String, int] = {"SEASON_SPRING": 0, "SEASON_SUMMER": 1, "SEASON_AUTUMN": 2, "SEASON_WINTER": 3}


static func register() -> void:
	for constant_name: String in CONSTANTS:
		TScript.register_constant(constant_name, CONSTANTS[constant_name])
	TScript.register("getseason", get_season)
	TScript.register("setseason", set_season)
	TScript.register("resetseason", reset_season)
	TScript.register("seasonbanner", season_banner)


static func get_season(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_var(TScriptCommands.arg(a, 0, TScript.RESULT), TBw2Season.current())
	return null


static func set_season(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TBw2Season.set_current(TScript.value(TScriptCommands.arg(a, 0)))
	return null


static func reset_season(_ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	TBw2Season.set_current(TBw2Season.target())
	return null


static func season_banner(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	if ctx.immediate or ctx.map == null:
		return null
	var season: int = TBw2Season.current()
	TMessage.close()
	TBw2Season.show_banner(ctx.map, season, season)
	return TBw2Season.banner_done
