class_name TBw2Obstacles
extends RefCounted
## The obstacles field moves clear in Pokémon projects, after B2W2's `res/field/scripts/global_10000.s`
## (the question, "<Pokémon> used <move>!", the HM pose and cut-in, then the effect) and, for what
## B2W2 does not have, La Base de Sky's `005_Overworld_FieldMoves.rb`:
##
## - Cut (`TBw2FieldEvent.Kind.CUT_TREE`, B2W2 Script_5 / Script_6): the tree goes away (`ActorDelete`
##   3 field frames after `CallCut`, then `SEQ_SE_FLD_02`). It comes back when the map is entered again.
## - Rock Smash (`Kind.ROCK_SMASH`): not in B2W2; Sky's `pbRockSmash` and `pbSmashEvent` (the rock
##   breaks and goes away), with `rock_smash_sound`.
## - Strength (`Kind.STRENGTH_BOULDER`, Script_1 / Script_2): once used, the boulders of the map can be
##   pushed ([TFieldObstacles]) until the player leaves it (B2W2 sets `EVENT_FLAG_0x0964`; here the
##   map flag `STRENGTH_FLAG`); a push plays `SEQ_SE_FLD_03`.
## - Waterfall (`TBehavior.WATERFALL`, Script_7 / Script_8): surfing, facing a waterfall against its
##   fall, interact asks and climbs it (`FieldWaterfallTCB`: `SEQ_SE_FLD_81`, landing `SEQ_SE_FLD_83`);
##   a swimmer is carried down a waterfall without a question (`SEQ_SE_FLD_82`).
##
## An obstacle's own break frames (a strip named like its sheet plus `BREAK_SUFFIX`, played as
## `cut_break_pose` / `rock_smash_break_pose`) play before it goes away when the sheet has them; B2W2
## has none (its slash is a 3D effect, `fldeff_cut.c`), Emerald's tree and rock have four.
@warning_ignore_start("integer_division")

const COMMAND_CUT: String = "cuttree"
const COMMAND_ROCK_SMASH: String = "rocksmash"
const COMMAND_STRENGTH: String = "strengthboulder"
const STRENGTH_FLAG: StringName = &"bw2_strength_on"
const BREAK_SUFFIX: String = "_break"
const SOUND_DIR: String = "res://addons/tessera_pokebw2/audio/se/"
const POSE_DIR: String = "res://addons/tessera_pokebw2/field/poses/"
## Project setting prefix of the sheet an obstacle wears when its character has none:
## `tessera/field/obstacle_sheets/cut_tree`, `rock_smash`, `strength_boulder` (Kuronia's template sets
## its own rocks there). Without the setting, `DEFAULT_SHEETS`.
const SHEET_SETTING: String = "tessera/field/obstacle_sheets/"
## Kind -> the Pokémon template's sheet: B2W2's tree, Emerald's rock and boulder.
const DEFAULT_SHEETS: Dictionary[String, String] = {
	"cut_tree": "res://assets/bw2/characters/cut_tree.png",
	"rock_smash": "res://assets/emerald/objects/breakable_rock.png",
	"strength_boulder": "res://assets/emerald/objects/pushable_boulder.png",
}
## Field frames (30 a second, 2 ticks each) between the effect and the obstacle going away, and after.
const REMOVE_DELAY_TICKS: int = 6
const AFTER_REMOVE_TICKS: int = 2

const KEY_CUT_LOOK: StringName = &"BW2_CUT_TREE"
const KEY_CUT_ASK: StringName = &"BW2_CUT_TREE_ASK"
const KEY_ROCK_LOOK: StringName = &"BW2_ROCK_SMASH_ROCK"
const KEY_ROCK_ASK: StringName = &"BW2_ROCK_SMASH_ASK"
const KEY_BOULDER_LOOK: StringName = &"BW2_STRENGTH_BOULDER"
const KEY_BOULDER_ASK: StringName = &"BW2_STRENGTH_ASK"
const KEY_STRENGTH_ON: StringName = &"BW2_STRENGTH_ON"
const KEY_STRENGTH_ALREADY: StringName = &"BW2_STRENGTH_ALREADY"
const KEY_WATERFALL_LOOK: StringName = &"BW2_WATERFALL"
const KEY_WATERFALL_ASK: StringName = &"BW2_WATERFALL_ASK"

## `SEQ_SE_FLD_02`, after the tree goes away.
static var cut_sound: AudioStream
## Played when the rock goes away. B2W2 has no Rock Smash on the map; `SEQ_SE_FLD_04` (a boulder
## dropping into a hole) is the nearest of its sounds.
static var rock_smash_sound: AudioStream
static var cut_break_pose: TPose
static var rock_smash_break_pose: TPose

static var _busy: bool = false


static func register() -> void:
	TScript.register(COMMAND_CUT, script_cut)
	TScript.register(COMMAND_ROCK_SMASH, script_rock_smash)
	TScript.register(COMMAND_STRENGTH, script_strength)
	cut_sound = _sound("fld_02")
	rock_smash_sound = _sound("fld_04")
	TFieldObstacles.push_sound = _sound("fld_03")
	TFieldObstacles.climb_sound = _sound("fld_81")
	TFieldObstacles.descend_sound = _sound("fld_82")
	TFieldObstacles.climb_land_sound = _sound("fld_83")
	TFieldObstacles.can_push = strength_active
	TFieldObstacles.add_interact(waterfall_interact)
	cut_break_pose = load(POSE_DIR + "cut_break.tres") as TPose
	rock_smash_break_pose = load(POSE_DIR + "rock_smash_break.tres") as TPose
	TBw2FieldMoves.register_move(TBw2FieldMoves.CUT, check_cut, use_cut)
	TBw2FieldMoves.register_move(TBw2FieldMoves.ROCK_SMASH, check_rock_smash, use_rock_smash)
	TBw2FieldMoves.register_move(TBw2FieldMoves.STRENGTH, check_strength, use_strength)
	TBw2FieldMoves.register_move(TBw2FieldMoves.WATERFALL, check_waterfall, use_waterfall)


static func _sound(sound_name: String) -> AudioStream:
	var path: String = SOUND_DIR + sound_name + ".ogg"
	return load(path) as AudioStream if ResourceLoader.exists(path) else null


## The sheet an obstacle of `kind` wears when its character has none: the project setting
## `SHEET_SETTING + <kind>`, else `DEFAULT_SHEETS`; null for other kinds or a missing file.
static func default_sheet(kind: TBw2FieldEvent.Kind) -> Texture2D:
	var key: String = ""
	match kind:
		TBw2FieldEvent.Kind.CUT_TREE:
			key = "cut_tree"
		TBw2FieldEvent.Kind.ROCK_SMASH:
			key = "rock_smash"
		TBw2FieldEvent.Kind.STRENGTH_BOULDER:
			key = "strength_boulder"
	if key.is_empty():
		return null
	var path: String = str(ProjectSettings.get_setting(SHEET_SETTING + key, DEFAULT_SHEETS[key]))
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Whether Strength was used on this map (the boulders can be pushed).
static func strength_active(_actor: TActor = null) -> bool:
	return TSave.state().map_flag(STRENGTH_FLAG)


static func is_busy() -> bool:
	return _busy


## The obstacle of `kind` the player faces (a character with a `TBw2FieldEvent` of that kind), or null.
static func obstacle_ahead(player: TesseraPlayer, kind: TBw2FieldEvent.Kind) -> TesseraActor:
	if player == null or player.map == null or player.actor == null:
		return null
	var target: TActor = player.map.world.find_interaction_target(player.actor)
	var node: TesseraActor = player.map.node_for_actor(target) if target != null else null
	if node == null or not node.visible:
		return null
	var event: TBw2FieldEvent = node.get_node_or_null("Pokemon") as TBw2FieldEvent
	return node if event != null and event.kind == kind else null


static func _user(move: String) -> TPokemon:
	return TBw2FieldMoves.user(TParty.current(), move) if TBw2FieldMoves.flag_allows(move) else null


## The translated text of `key` with `values`; `{move}` is the name of `move` (`TBw2FieldMoves.move_name`).
static func _text(key: StringName, values: Dictionary = {}, move: String = "") -> String:
	var all: Dictionary = values.duplicate()
	if not move.is_empty():
		all["move"] = TBw2FieldMoves.move_name(move)
	return str(TranslationServer.translate(key)).format(all)


## Cut on `node` (a cuttable tree). With `pokemon` null it asks (talking to the tree, Script_5):
## without a Pokémon for Cut it only says the tree can be cut. Returns whether the tree was cut.
static func cut(player: TesseraPlayer, node: TesseraActor, pokemon: TPokemon = null) -> bool:
	return await _clear(player, node, TBw2FieldMoves.CUT, pokemon, KEY_CUT_LOOK, KEY_CUT_ASK, cut_break_pose, cut_sound)


## Rock Smash on `node` (a breakable rock), as `cut` (Sky's `pbRockSmash`, `pbSmashEvent`).
static func rock_smash(player: TesseraPlayer, node: TesseraActor, pokemon: TPokemon = null) -> bool:
	return await _clear(player, node, TBw2FieldMoves.ROCK_SMASH, pokemon, KEY_ROCK_LOOK, KEY_ROCK_ASK, rock_smash_break_pose, rock_smash_sound)


static func _clear(player: TesseraPlayer, node: TesseraActor, move: String, pokemon: TPokemon, look_key: StringName,
		ask_key: StringName, pose: TPose, sound: AudioStream) -> bool:
	if _busy or player == null or node == null or not player.is_inside_tree():
		return false
	var tree: SceneTree = player.get_tree()
	var owner: TBw2Obstacles = TBw2Obstacles.new()
	_busy = true
	player.player_controller.lock(owner)
	var used: TPokemon = pokemon
	var go: bool = true
	if used == null:
		used = _user(move)
		if used == null:
			await TMessage.show(tree, _text(look_key))
			go = false
		else:
			go = await TMessage.ask(tree, _text(ask_key, {}, move))
	if go and is_instance_valid(player) and is_instance_valid(node):
		await TBw2FieldMoves.announce(player, used, move)
		if is_instance_valid(node):
			await remove(node, pose, sound)
	if is_instance_valid(player):
		player.player_controller.unlock(owner)
	_busy = false
	return go


## Takes an obstacle off the map until it is entered again: its break frames when its sheet has them
## (`pose`), else `REMOVE_DELAY_TICKS`; then it goes and `sound` plays.
static func remove(node: TesseraActor, pose: TPose, sound: AudioStream) -> void:
	var tree: SceneTree = node.get_tree()
	if pose != null and TFieldPose.sheet_for(node, pose) != null:
		await TFieldPose.play(node, pose)
	else:
		for i: int in REMOVE_DELAY_TICKS:
			await tree.physics_frame
	if not is_instance_valid(node):
		return
	var scripts: TesseraMapScripts = TesseraMapScripts.of(node.map) if node.map != null else null
	if scripts != null:
		scripts.remove_object(node, false)
	else:
		node.visible = false
		if node.map != null:
			node.map.unregister_actor_node(node)
	TAudio.play_sfx(sound)
	for i: int in AFTER_REMOVE_TICKS:
		await tree.physics_frame


## Strength at a boulder (Script_1; `pokemon` given: from the party screen, Script_2, no question).
## Returns whether Strength is on for the map afterwards.
static func strength(player: TesseraPlayer, pokemon: TPokemon = null) -> bool:
	if _busy or player == null or not player.is_inside_tree():
		return false
	var tree: SceneTree = player.get_tree()
	var owner: TBw2Obstacles = TBw2Obstacles.new()
	_busy = true
	player.player_controller.lock(owner)
	var used: TPokemon = pokemon
	if strength_active():
		await TMessage.show(tree, _text(KEY_STRENGTH_ALREADY, {}, TBw2FieldMoves.STRENGTH))
	else:
		var go: bool = true
		if used == null:
			used = _user(TBw2FieldMoves.STRENGTH)
			if used == null:
				await TMessage.show(tree, _text(KEY_BOULDER_LOOK))
				go = false
			else:
				go = await TMessage.ask(tree, _text(KEY_BOULDER_ASK, {}, TBw2FieldMoves.STRENGTH))
		if go and is_instance_valid(player):
			TSave.state().set_map_flag(STRENGTH_FLAG)
			await TBw2FieldMoves.announce(player, used, TBw2FieldMoves.STRENGTH)
			await TMessage.show(tree, _text(KEY_STRENGTH_ON, {"pokemon": used.display_name()}, TBw2FieldMoves.STRENGTH))
	if is_instance_valid(player):
		player.player_controller.unlock(owner)
	_busy = false
	return strength_active()


## Interact found nobody: a surfing player facing a waterfall against its fall is asked (Script_7).
static func waterfall_interact(player: TesseraPlayer) -> bool:
	if _busy or TFieldObstacles.waterfall_ahead(player.map.world, player.actor) == Vector2i(-1, -1):
		return false
	waterfall(player)
	return true


## Waterfall: asks (or, with `pokemon` from the party screen, Script_8, only the cut-in) and climbs.
static func waterfall(player: TesseraPlayer, pokemon: TPokemon = null) -> bool:
	if _busy or player == null or not player.is_inside_tree():
		return false
	var tree: SceneTree = player.get_tree()
	var owner: TBw2Obstacles = TBw2Obstacles.new()
	_busy = true
	player.player_controller.lock(owner)
	var used: TPokemon = pokemon
	var go: bool = true
	if used == null:
		used = _user(TBw2FieldMoves.WATERFALL)
		if used == null:
			await TMessage.show(tree, _text(KEY_WATERFALL_LOOK))
			go = false
		else:
			go = await TMessage.ask(tree, _text(KEY_WATERFALL_ASK, {}, TBw2FieldMoves.WATERFALL))
	if go and is_instance_valid(player):
		await TBw2FieldMoves.announce(player, used, TBw2FieldMoves.WATERFALL, pokemon == null)
	if is_instance_valid(player):
		player.player_controller.unlock(owner)
		if go:
			await TFieldObstacles.climb(player)
	_busy = false
	return go


static func check_cut(player: TesseraPlayer) -> String:
	return "" if obstacle_ahead(player, TBw2FieldEvent.Kind.CUT_TREE) != null else TBw2FieldMoves.KEY_CANT_USE


static func check_rock_smash(player: TesseraPlayer) -> String:
	return "" if obstacle_ahead(player, TBw2FieldEvent.Kind.ROCK_SMASH) != null else TBw2FieldMoves.KEY_CANT_USE


static func check_strength(player: TesseraPlayer) -> String:
	return "" if obstacle_ahead(player, TBw2FieldEvent.Kind.STRENGTH_BOULDER) != null else TBw2FieldMoves.KEY_CANT_USE


static func check_waterfall(player: TesseraPlayer) -> String:
	if TFieldObstacles.waterfall_ahead(player.map.world, player.actor) == Vector2i(-1, -1):
		return TBw2FieldMoves.KEY_CANT_USE
	return ""


static func use_cut(player: TesseraPlayer, pokemon: TPokemon) -> void:
	await cut(player, obstacle_ahead(player, TBw2FieldEvent.Kind.CUT_TREE), pokemon)


static func use_rock_smash(player: TesseraPlayer, pokemon: TPokemon) -> void:
	await rock_smash(player, obstacle_ahead(player, TBw2FieldEvent.Kind.ROCK_SMASH), pokemon)


static func use_strength(player: TesseraPlayer, pokemon: TPokemon) -> void:
	await strength(player, pokemon)


static func use_waterfall(player: TesseraPlayer, pokemon: TPokemon) -> void:
	await waterfall(player, pokemon)


static func script_cut(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	return _run_script(ctx, func(player: TesseraPlayer, node: TesseraActor) -> void: await cut(player, node))


static func script_rock_smash(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	return _run_script(ctx, func(player: TesseraPlayer, node: TesseraActor) -> void: await rock_smash(player, node))


static func script_strength(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	return _run_script(ctx, func(player: TesseraPlayer, _node: TesseraActor) -> void: await strength(player))


static func _run_script(ctx: TScriptContext, action: Callable) -> Variant:
	var player: TesseraPlayer = ctx.player()
	if ctx.immediate or player == null or ctx.target == null:
		return null
	var done: Array[bool] = [false]
	_run(action, player, ctx.target, done)
	return func() -> bool: return done[0]


static func _run(action: Callable, player: TesseraPlayer, node: TesseraActor, done: Array[bool]) -> void:
	await action.call(player, node)
	done[0] = true
