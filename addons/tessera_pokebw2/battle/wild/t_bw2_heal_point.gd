class_name TBw2HealPoint
extends RefCounted
## Where the player wakes up after blacking out: the place of the last heal (Black 2 / White 2
## returns to the last Pokémon Center the player used, `respawn_zone.c`). Kept in the game state
## (`TSave.state()`), so it is saved with the game: the text `pokebw2_heal_map` and the variables
## `pokebw2_heal_x`, `pokebw2_heal_y`, `pokebw2_heal_facing`.
##
## Scripts: the special `HealPlayerParty` heals the party and records the player's place; the
## command `setrespawn` only records it (its argument, a heal location of pokeemerald, is ignored).

const MAP_TEXT: StringName = &"pokebw2_heal_map"
const X_VAR: StringName = &"pokebw2_heal_x"
const Y_VAR: StringName = &"pokebw2_heal_y"
const FACING_VAR: StringName = &"pokebw2_heal_facing"


static func register_script() -> void:
	TScript.register_special("HealPlayerParty", heal_player_party)
	TScript.register("setrespawn", set_respawn)


static func heal_player_party(ctx: TScriptContext) -> Variant:
	TParty.current().heal_all()
	if ctx != null:
		set_here(ctx.map, ctx.player())
	return null


static func set_respawn(ctx: TScriptContext, _args: PackedStringArray) -> Variant:
	if ctx != null:
		set_here(ctx.map, ctx.player())
	return null


## Records the player's place on `map` (the first player when `player` is null).
static func set_here(map: TesseraMap, player: TesseraPlayer = null) -> bool:
	if map == null:
		return false
	var who: TesseraPlayer = player
	if who == null and not map.get_players().is_empty():
		who = map.get_players()[0]
	if who == null or who.actor == null:
		return false
	set_point(map.scene_path(), who.actor.cell, who.actor.facing)
	return true


static func set_point(map_path: String, cell: Vector2i, facing: int) -> void:
	var state: TGameState = TSave.state()
	state.set_text(MAP_TEXT, map_path)
	state.set_var(X_VAR, cell.x)
	state.set_var(Y_VAR, cell.y)
	state.set_var(FACING_VAR, facing)


static func has_point() -> bool:
	return not map_path().is_empty()


static func map_path() -> String:
	return TSave.state().get_text(MAP_TEXT, "")


static func cell() -> Vector2i:
	return Vector2i(TSave.state().get_var(X_VAR), TSave.state().get_var(Y_VAR))


static func facing() -> int:
	return TSave.state().get_var(FACING_VAR, TDir.DOWN)


static func clear() -> void:
	var state: TGameState = TSave.state()
	state.forget_text(MAP_TEXT)
	state.forget_var(X_VAR)
	state.forget_var(Y_VAR)
	state.forget_var(FACING_VAR)
