class_name TBw2HealPoint
extends RefCounted
## Where the player wakes up after blacking out: the place of the last heal (Black 2 / White 2
## returns to the last Pokémon Center the player used, `respawn_zone.c`). Kept in the game state
## (`TSave.state()`), so it is saved with the game: the text `pokebw2_heal_map` and the variables
## `pokebw2_heal_x`, `pokebw2_heal_y`, `pokebw2_heal_facing`.
##
## The place is the map's respawn point (`TBw2MapProperties.respawn_x/_y/_facing`, set in the map
## editor: the player's bed, a Pokémon Center's counter) when it has one, else where the player stands.
##
## Scripts: the special `HealPlayerParty` heals the party and records the place; `setrespawn` only
## records it; `setrespawn(MAP_X)` records the respawn point of another map (read when the player is
## taken there: the cell is kept as (-1, -1)); a pokeemerald heal location argument (HEAL_LOCATION_X)
## counts as none.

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
		var line: TFollowers = TFollowers.of(ctx.map)
		if line != null:
			line.come_out()
	return null


static func set_respawn(ctx: TScriptContext, args: PackedStringArray) -> Variant:
	if ctx == null:
		return null
	var named: String = TScriptCommands.arg(args, 0)
	if named.begins_with("MAP_") or named.begins_with("res://"):
		var path: String = TScript.map_scene_path(named)
		if path.is_empty():
			ctx.fail("setrespawn: there is no map '%s'" % named)
			return null
		set_point(path, Vector2i(-1, -1), TDir.DOWN)
		return null
	set_here(ctx.map, ctx.player())
	return null


## The respawn point a map file sets (cell and facing), or a cell of (-1, -1).
static func map_point(path: String) -> Array:
	if not ResourceLoader.exists(path):
		return [Vector2i(-1, -1), TDir.DOWN]
	var packed: PackedScene = load(path) as PackedScene
	var state: SceneState = packed.get_state() if packed != null else null
	if state == null:
		return [Vector2i(-1, -1), TDir.DOWN]
	for i: int in state.get_node_property_count(0):
		if state.get_node_property_name(0, i) == &"properties":
			var props: TBw2MapProperties = state.get_node_property_value(0, i) as TBw2MapProperties
			if props != null:
				return [props.respawn_cell(), props.respawn_facing]
	return [Vector2i(-1, -1), TDir.DOWN]


## Records the player's place on `map` (the first player when `player` is null).
static func set_here(map: TesseraMap, player: TesseraPlayer = null) -> bool:
	if map == null:
		return false
	var who: TesseraPlayer = player
	if who == null and not map.get_players().is_empty():
		who = map.get_players()[0]
	var props: TBw2MapProperties = TBw2MapProperties.of(map)
	if props != null and props.respawn_cell().x >= 0:
		set_point(map.scene_path(), props.respawn_cell(), props.respawn_facing)
		return true
	if who == null or who.actor == null:
		return false
	set_point(map.scene_path(), who.actor.cell, who.actor.facing)
	return true


static func set_point(p_map_path: String, p_cell: Vector2i, p_facing: int) -> void:
	var state: TGameState = TSave.state()
	state.set_text(MAP_TEXT, p_map_path)
	state.set_var(X_VAR, p_cell.x)
	state.set_var(Y_VAR, p_cell.y)
	state.set_var(FACING_VAR, p_facing)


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
