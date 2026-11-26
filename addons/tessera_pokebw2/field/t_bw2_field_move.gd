class_name TBw2FieldMove
extends RefCounted
## A Pokémon's move used on the map, as B2W2's `global_10000` scripts: the player takes the
## "use HM" pose (`PlayerSetSpecialSequence 128` and `Move 162`: four frames of raising a Poké Ball,
## two field frames each, then held), the cut-in plays with the Pokémon (`PlayHMCutInEffect`), and
## the player's walking frames come back (`PlayerSetSpecialSequence 8`). The cut-in is the scene of
## the screen id `field_move_cut_in`, shown over the map ([TMapOverlay]). Also the item pose: when an
## item is found or obtained the player holds it up (`PlayerSetSpecialSequence 16` and `Move 154`).
## Script commands: `fieldmoveanim(SLOT)`, `playhmcutineffect(SLOT)` (`PlayHMCutInEffect`).

const SCREEN_ID: StringName = &"field_move_cut_in"
const SCENE: String = "res://addons/tessera_pokebw2/screens/field_move/bw2_field_move_cut_in.tscn"
const FIELD_MOVE_POSE: String = "res://addons/tessera_pokebw2/field/poses/field_move.tres"
const ITEM_USE_POSE: String = "res://addons/tessera_pokebw2/field/poses/item_use.tres"

static var _cut_in: TBw2FieldMoveCutIn


static func register() -> void:
	TGameScreens.register(SCREEN_ID, SCENE)
	TFieldPose.register(TFieldPose.FIELD_MOVE, load(FIELD_MOVE_POSE) as TPose)
	TFieldPose.register(TFieldPose.ITEM_USE, load(ITEM_USE_POSE) as TPose)
	TScript.register("fieldmoveanim", script_field_move)
	TScript.register("playhmcutineffect", script_cut_in)
	TScript.register("PlayHMCutInEffect", script_cut_in)


## The cut-in on screen, or null.
static func cut_in() -> TBw2FieldMoveCutIn:
	return _cut_in if is_instance_valid(_cut_in) and _cut_in.is_playing() else null


## The whole sequence: the pose, the cut-in with `pokemon`, the walking frames again. The player is
## locked meanwhile. Returns when it is over.
static func use(player: TesseraActor, pokemon: TPokemon) -> void:
	if player == null or not player.is_inside_tree():
		return
	var tree: SceneTree = player.get_tree()
	var owner: TBw2FieldMove = TBw2FieldMove.new()
	var controller: TPlayerController = player.actor.controller as TPlayerController if player.actor != null else null
	if controller != null:
		controller.lock(owner)
	await TFieldPose.play(player, TFieldPose.named(TFieldPose.FIELD_MOVE))
	await play_cut_in(tree, pokemon)
	if is_instance_valid(player):
		TFieldPose.end(player)
	if controller != null:
		controller.unlock(owner)


## Shows the cut-in with `pokemon` and returns when it is over.
static func play_cut_in(tree: SceneTree, pokemon: TPokemon) -> void:
	var node: TBw2FieldMoveCutIn = show_cut_in(tree, pokemon)
	if node == null:
		return
	await node.finished
	if is_instance_valid(node):
		node.queue_free()


## Starts the cut-in with `pokemon` without waiting (null when the scene cannot be loaded).
static func show_cut_in(tree: SceneTree, pokemon: TPokemon) -> TBw2FieldMoveCutIn:
	if is_instance_valid(_cut_in):
		_cut_in.queue_free()
	_cut_in = null
	var path: String = TGameScreens.scene_path(SCREEN_ID)
	var packed: PackedScene = load(path if not path.is_empty() else SCENE) as PackedScene
	var node: TBw2FieldMoveCutIn = packed.instantiate() as TBw2FieldMoveCutIn if packed != null else null
	if node == null:
		push_error("TBw2FieldMove: %s is not a TBw2FieldMoveCutIn" % path)
		return null
	TMapOverlay.viewport(tree, TMapOverlay.FIELD_EFFECT_LAYER).add_child(node)
	node.finished.connect(node.queue_free)
	_cut_in = node
	node.play(pokemon)
	return node


static func _party_pokemon(ctx: TScriptContext, a: PackedStringArray) -> TPokemon:
	var slot: int = TScript.value(TScriptCommands.arg(a, 0, "0"))
	var party: TParty = TParty.current()
	if slot < 0 or slot >= party.members.size() or party.at(slot) == null:
		ctx.fail("there is no Pokémon in party slot %d" % slot)
		return null
	return party.at(slot)


## `fieldmoveanim(SLOT)`: the pose, the cut-in with the party Pokémon in SLOT, the walking frames.
static func script_field_move(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var pokemon: TPokemon = _party_pokemon(ctx, a)
	var node: TesseraPlayer = ctx.player()
	if pokemon == null or node == null or ctx.immediate:
		return null
	var done: Array[bool] = [false]
	_run_use(node, pokemon, done)
	return func() -> bool: return done[0]


## `playhmcutineffect(SLOT)` (`PlayHMCutInEffect`): only the cut-in, as B2W2's command.
static func script_cut_in(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var pokemon: TPokemon = _party_pokemon(ctx, a)
	var tree: SceneTree = ctx.tree()
	if pokemon == null or tree == null or ctx.immediate:
		return null
	var done: Array[bool] = [false]
	_run_cut_in(tree, pokemon, done)
	return func() -> bool: return done[0]


static func _run_use(node: TesseraActor, pokemon: TPokemon, done: Array[bool]) -> void:
	await use(node, pokemon)
	done[0] = true


static func _run_cut_in(tree: SceneTree, pokemon: TPokemon, done: Array[bool]) -> void:
	await play_cut_in(tree, pokemon)
	done[0] = true
