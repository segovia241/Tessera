extends TTest
## Field moves in Pokémon projects: who uses a move (knows it; or can learn it with
## FLAG_FIELD_MOVES_WITHOUT_LEARNING on; never an Egg), the required flags, Surf on the same rule, the
## party screen's entries, and on Route 104 the obstacles: Cut (question, used, the tree goes), Rock
## Smash (the rock breaks with Emerald's frames), Strength (question, then the boulder is pushed) and
## Waterfall (question, climb), each with the Pokémon that would use it, plus the party screen's use.

const ROUTE_104: String = "res://tests/fixtures/pokebw2_maps/maps/route_104.tscn"
const TREE_SHEET: String = "res://templates/pokebw2/assets/bw2/characters/cut_tree.png"
const ROCK_SHEET: String = "res://templates/pokebw2/assets/emerald/objects/breakable_rock.png"
const BOULDER_SHEET: String = "res://templates/pokebw2/assets/emerald/objects/pushable_boulder.png"

class Held:
	extends TInputSource
	var dir: int = TDir.NONE

	func direction() -> int:
		return dir


var _map: TesseraMap
var _held: Held = Held.new()
var _player: TesseraPlayer


func run() -> void:
	time_limit = 150.0
	TGameBoot.ensure()
	TSave.new_game()
	TLocale.load_once()
	TranslationServer.set_locale("en")
	_test_rule()
	_test_party_entries()
	await _test_sheets()
	await _load_route()
	if _map == null:
		return
	await _test_cut()
	await _test_rock_smash()
	await _test_strength()
	await _test_waterfall()
	await _test_party_use()
	TParty.current().clear()
	TGameFlags.set_value(TBw2Flags.FIELD_MOVES_WITHOUT_LEARNING, false)


func _without_learning(on: bool) -> void:
	TGameFlags.set_value(TBw2Flags.FIELD_MOVES_WITHOUT_LEARNING, on)


func _test_rule() -> void:
	check(not TBw2Flags.field_moves_without_learning(), "rule: off by default (B2W2)")
	var party: TParty = TParty.new()
	var magikarp: TPokemon = TPokemon.create("Magikarp", 20)
	var oshawott: TPokemon = TPokemon.create("Oshawott", 20)
	oshawott.moves = PackedStringArray(["tackle"])
	party.add(magikarp)
	party.add(oshawott)
	check(not TBw2FieldMoves.can_learn(magikarp, "cut"), "rule: Magikarp cannot learn Cut")
	check(TBw2FieldMoves.can_learn(oshawott, "cut") and TBw2FieldMoves.can_learn(oshawott, "surf"), "rule: Oshawott can learn Cut and Surf")
	check(TBw2FieldMoves.user(party, "cut") == null, "rule: off, nobody knows Cut")
	check(TBw2Surf.surfer(party) == null and not TBw2Surf.allowed(party), "rule: off, nobody surfs")
	_without_learning(true)
	check(TBw2FieldMoves.user(party, "cut") == oshawott, "rule: on, the one that can learn it")
	check(TBw2Surf.surfer(party) == oshawott and TBw2Surf.allowed(party), "rule: on, Surf follows it")
	check(not oshawott.knows_move("cut") and oshawott.moves.size() == 1, "rule: no move slot taken")
	var egg: TPokemon = TPokemon.create("Oshawott", 1)
	egg.egg = true
	var eggs: TParty = TParty.new()
	eggs.add(egg)
	check(TBw2FieldMoves.user(eggs, "cut") == null, "rule: never an Egg")
	var knower: TPokemon = TPokemon.create("Bulbasaur", 20)
	knower.learn_move("cut", 0)
	party.add(knower)
	check(TBw2FieldMoves.user(party, "cut") == knower, "rule: one that knows it comes first")
	TBw2FieldMoves.required_flags["cut"] = "FLAG_TEST_CUT_BADGE"
	check(not TBw2FieldMoves.allowed("cut", party), "rule: a required flag that is off forbids it")
	TSave.state().set_flag(&"FLAG_TEST_CUT_BADGE")
	check(TBw2FieldMoves.allowed("cut", party), "rule: allowed once the flag is on")
	TBw2FieldMoves.required_flags.erase("cut")
	_without_learning(false)
	check(TBw2FieldMoves.user(party, "cut") == knower, "rule: off, the one that knows it")


func _test_party_entries() -> void:
	var screen: TPartyScreen = TPartyScreen.new()
	var party: TParty = TParty.new()
	var oshawott: TPokemon = TPokemon.create("Oshawott", 20)
	oshawott.moves = PackedStringArray(["tackle"])
	party.add(oshawott)
	screen.party = party
	var entries: Array[Dictionary] = []
	TBw2FieldMoves.party_entries(screen, 0, entries)
	check(entries.is_empty(), "party: off, no field move it does not know")
	oshawott.learn_move("surf", 1)
	TBw2FieldMoves.party_entries(screen, 0, entries)
	check(entries.size() == 1 and str(entries[0]["id"]) == "field_move_surf" and str(entries[0]["text"]) == "Surf", "party: the field moves it knows")
	entries.clear()
	_without_learning(true)
	var learner: TPokemon = TPokemon.create("Oshawott", 20)
	learner.moves = PackedStringArray(["tackle"])
	party.add(learner)
	check(TBw2FieldMoves.can_use(learner, "cut"), "party: on, the second Oshawott can use Cut on the map")
	TBw2FieldMoves.party_entries(screen, 1, entries)
	check(entries.is_empty(), "party: on, a Pokémon that only can learn Cut has no Cut entry")
	learner.learn_move("cut", 1)
	learner.learn_move("waterfall", 2)
	TBw2FieldMoves.party_entries(screen, 1, entries)
	var ids: PackedStringArray = PackedStringArray()
	for entry: Dictionary in entries:
		ids.append(str(entry["id"]).trim_prefix("field_move_"))
	check_eq(ids, PackedStringArray(["cut", "waterfall"]), "party: one that knows Cut and Waterfall lists them, in the order of MOVES")
	_without_learning(false)
	screen.free()


func _test_sheets() -> void:
	var setting: String = TBw2Obstacles.SHEET_SETTING + "rock_smash"
	check(TBw2Obstacles.default_sheet(TBw2FieldEvent.Kind.ITEM) == null, "sheets: none for an item ball")
	ProjectSettings.set_setting(setting, "res://addons/tessera_kuronia/art/field/rock_smash_rock.png")
	var rock: Texture2D = TBw2Obstacles.default_sheet(TBw2FieldEvent.Kind.ROCK_SMASH)
	check(rock != null and rock.resource_path.ends_with("rock_smash_rock.png"), "sheets: the project setting picks Kuronia's rock")
	var actor: TesseraActor = TesseraActor.new()
	var data: TBw2FieldEvent = TBw2FieldEvent.new()
	data.name = "Pokemon"
	data.kind = TBw2FieldEvent.Kind.ROCK_SMASH
	actor.add_child(data)
	root.add_child(actor)
	await process_frame
	check(actor.sheet == rock, "sheets: a rock without a sheet wears it")
	actor.free()
	ProjectSettings.set_setting(setting, null)
	check(TBw2Obstacles.default_sheet(TBw2FieldEvent.Kind.ROCK_SMASH) == null, "sheets: without it, the template's (not in this repository)")
	check_eq(TBw2Obstacles._text(TBw2Obstacles.KEY_WATERFALL_ASK, {}, "waterfall"), "It's a large waterfall. Would you like to use Waterfall?", "texts: the move's name comes in through {move}")


func _frames(n: int) -> void:
	for i: int in n:
		await physics_frame


func _until(done: Callable, limit: int = 600) -> bool:
	for i: int in limit:
		if done.call():
			return true
		await physics_frame
	return done.call()


## Presses through the messages; `yes` answers the questions. Returns (questions, pages).
func _answer(yes: bool, limit: int = 900) -> Vector2i:
	var questions: int = 0
	var pages: int = 0
	var frames: int = 0
	var idle: int = 0
	while frames < limit and idle < 150:
		var box: TMessageScreen = TGameScreens.top() as TMessageScreen
		if box != null:
			idle = 0
			if box.is_choosing() and box.text.is_finished():
				questions += 1
				box._action(&"interact" if yes else &"cancel")
			elif box.text.is_finished() or box.text.is_prompting():
				pages += 1
				box.press()
		else:
			idle += 1
		await physics_frame
		frames += 1
	return Vector2i(questions, pages)


func _load_route() -> void:
	_map = (load(ROUTE_104) as PackedScene).instantiate() as TesseraMap
	root.add_child(_map)
	current_scene = _map
	TesseraMapScripts.of(_map, true)
	await _frames(40)
	TGameScreens.close_all()
	_player = _map.get_players()[0] if not _map.get_players().is_empty() else null
	check(_player != null, "route: Route 104 and its player")
	if _player == null:
		_map = null


## A land cell with `free` walkable land cells to its right and nobody there.
func _land_row(free: int, skip: Array[Vector2i] = []) -> Vector2i:
	var g: TMapGrid = _map.grid
	for y: int in range(g.rect.position.y + 2, g.rect.end.y - 2):
		for x: int in range(g.rect.position.x + 2, g.rect.end.x - free - 2):
			var ok: bool = true
			for i: int in free + 1:
				var c: Vector2i = Vector2i(x + i, y)
				if g.is_blocked(c) or g.is_water(c) or g.behavior_at(c) != TBehavior.NORMAL or _map.world.actor_at(c) != null \
						or skip.has(c) or g.elevation_at(c) != g.elevation_at(Vector2i(x, y)):
					ok = false
					break
			if ok:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _obstacle(node_name: String, cell: Vector2i, kind: TBw2FieldEvent.Kind, sheet: String) -> TesseraActor:
	var actor: TesseraActor = TesseraActor.new()
	actor.name = node_name
	actor.position = Vector2(cell.x * 16 + 8, (cell.y + 1) * 16)
	actor.sheet = load(sheet) as Texture2D
	actor.turns_to_talker = false
	actor.walk_area = Vector2i(0, 0)
	var event: TesseraEvent = TesseraEvent.new()
	event.name = "Event"
	actor.add_child(event)
	var data: TBw2FieldEvent = TBw2FieldEvent.new()
	data.name = "Pokemon"
	data.kind = kind
	actor.add_child(data)
	_map.add_child(actor)
	_map.register_actor_node(actor)
	return actor


func _talk(actor: TesseraActor) -> void:
	var event: TesseraEvent = actor.get_node("Event") as TesseraEvent
	var parts: PackedStringArray = event.script_label.rsplit(":", true, 1)
	TScript.run(_map, parts[0], parts[1], actor)


func _party(species: String, knows: String = "") -> TPokemon:
	TParty.current().clear()
	var pokemon: TPokemon = TPokemon.create(species, 30)
	pokemon.moves = PackedStringArray(["tackle"])
	if not knows.is_empty():
		pokemon.learn_move(knows, 1)
	TParty.current().add(pokemon)
	return pokemon


func _test_cut() -> void:
	var at: Vector2i = _land_row(2)
	check(at != Vector2i(-1, -1), "cut: a place on Route 104")
	var tree: TesseraActor = _obstacle("ZzCutTree", at + Vector2i.RIGHT, TBw2FieldEvent.Kind.CUT_TREE, TREE_SHEET)
	_map.world.place_actor(_player.actor, at, TDir.RIGHT)
	check(TBw2FieldEvents.source(tree.get_node("Pokemon") as TBw2FieldEvent).contains(TBw2Obstacles.COMMAND_CUT), "cut: the tree's script cuts")
	check(TBw2Obstacles.obstacle_ahead(_player, TBw2FieldEvent.Kind.CUT_TREE) == tree, "cut: the tree ahead")
	check(_map.world.resolve_move(_player.actor, TDir.RIGHT) & TCollision.ACTOR, "cut: the tree blocks the way")
	_party("Magikarp")
	_talk(tree)
	var looked: Vector2i = await _answer(true)
	check(looked.x == 0 and looked.y >= 1, "cut: without a Pokémon for Cut only a message (%s)" % str(looked))
	check(tree.visible, "cut: the tree stays")
	_party("Oshawott")
	_talk(tree)
	var refused: Vector2i = await _answer(false)
	check(refused.x == 0, "cut: off, Oshawott that does not know Cut is not asked")
	_without_learning(true)
	_talk(tree)
	var answered: Vector2i = await _answer(true)
	check(answered.x == 1 and answered.y >= 1, "cut: on, asked, then who used Cut (%s)" % str(answered))
	check(await _until(func() -> bool: return not tree.visible), "cut: the tree goes")
	check(_map.world.actor_at(at + Vector2i.RIGHT) == null, "cut: the way is open")
	check(TAudio.last_sfx() == TBw2Obstacles.cut_sound and TBw2Obstacles.cut_sound != null, "cut: SEQ_SE_FLD_02")
	check(await _until(func() -> bool: return not _player.player_controller.is_locked()), "cut: free afterwards")
	_without_learning(false)


func _test_rock_smash() -> void:
	var at: Vector2i = _land_row(2)
	var rock: TesseraActor = _obstacle("ZzRock", at + Vector2i.RIGHT, TBw2FieldEvent.Kind.ROCK_SMASH, ROCK_SHEET)
	_map.world.place_actor(_player.actor, at, TDir.RIGHT)
	check(TFieldPose.sheet_for(rock, TBw2Obstacles.rock_smash_break_pose) != null, "rock: Emerald's break frames beside its sheet")
	_party("Geodude", "rocksmash")
	_talk(rock)
	var answered: Vector2i = await _answer(true)
	check(answered.x == 1, "rock: asked")
	check(await _until(func() -> bool: return TFieldPose.is_posing(rock) or not rock.visible), "rock: something happens")
	check(TFieldPose.is_posing(rock), "rock: its break frames play")
	check(await _until(func() -> bool: return not rock.visible), "rock: the rock goes")
	check(TAudio.last_sfx() == TBw2Obstacles.rock_smash_sound, "rock: its sound")
	await _until(func() -> bool: return not _player.player_controller.is_locked())


func _test_strength() -> void:
	var at: Vector2i = _land_row(3)
	var boulder: TesseraActor = _obstacle("ZzBoulder", at + Vector2i.RIGHT, TBw2FieldEvent.Kind.STRENGTH_BOULDER, BOULDER_SHEET)
	check(boulder.pushable and boulder.actor.pushable, "strength: the boulder is pushable")
	_map.world.place_actor(_player.actor, at, TDir.RIGHT)
	_party("Machop", "strength")
	check(not TBw2Obstacles.strength_active(), "strength: off on entering the map")
	check_eq(_map.world.resolve_move(_player.actor, TDir.RIGHT), TCollision.ACTOR, "strength: the boulder blocks until Strength is used")
	_talk(boulder)
	var answered: Vector2i = await _answer(true)
	check(answered.x == 1 and answered.y >= 2, "strength: asked, used, made it possible (%s)" % str(answered))
	check(TBw2Obstacles.strength_active(), "strength: on for this map")
	await _until(func() -> bool: return not _player.player_controller.is_locked())
	check_eq(_map.world.resolve_move(_player.actor, TDir.RIGHT), TCollision.PUSH, "strength: walking into it pushes")
	var sources: Array[TInputSource] = _player.input_sources
	_player.input_sources = [_held] as Array[TInputSource]
	_held.dir = TDir.RIGHT
	var pushed: bool = await _until(func() -> bool: return boulder.actor.cell == at + Vector2i(2, 0), 60)
	check(pushed, "strength: pushed one cell")
	check(TAudio.last_sfx() == TFieldObstacles.push_sound and TFieldObstacles.push_sound != null, "strength: SEQ_SE_FLD_03")
	_held.dir = TDir.NONE
	TSave.state().clear_map_flags()
	check(not TBw2Obstacles.strength_active(), "strength: off again when a map starts")
	_held.dir = TDir.NONE
	await _frames(20)
	_player.input_sources = sources


func _water_column() -> Vector2i:
	var g: TMapGrid = _map.grid
	for x: int in range(g.rect.position.x, g.rect.end.x):
		for y: int in range(g.rect.position.y, g.rect.end.y - 4):
			var ok: bool = true
			for i: int in 4:
				var c: Vector2i = Vector2i(x, y + i)
				if not g.is_water(c) or g.is_blocked(c) or _map.world.actor_at(c) != null or g.elevation_at(c) != g.elevation_at(Vector2i(x, y)):
					ok = false
					break
			if ok:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _test_waterfall() -> void:
	var top: Vector2i = _water_column()
	check(top != Vector2i(-1, -1), "waterfall: water on Route 104")
	var g: TMapGrid = _map.grid
	var elevation: int = g.elevation_at(top)
	for i: int in [1, 2]:
		g.set_cell(top + Vector2i(0, i), false, elevation, TBehavior.WATERFALL)
	var below: Vector2i = top + Vector2i(0, 3)
	_map.world.place_actor(_player.actor, below, TDir.UP)
	_player.actor.swimming = true
	_party("Magikarp")
	check(TFieldObstacles.on_interact(_player), "waterfall: interact facing it reaches the module")
	var looked: Vector2i = await _answer(true)
	check(looked.x == 0 and looked.y >= 1, "waterfall: without Waterfall only a message")
	_party("Oshawott")
	_without_learning(true)
	TFieldObstacles.on_interact(_player)
	var answered: Vector2i = await _answer(true)
	check(answered.x == 1, "waterfall: asked")
	check(await _until(func() -> bool: return _player.actor.cell == top and not _player.actor.is_moving() and not TFieldObstacles.is_climbing(_player.actor)), "waterfall: climbed to the water above (%s)" % str(_player.actor.cell))
	await _until(func() -> bool: return not _player.player_controller.is_locked())
	for i: int in [1, 2]:
		g.set_cell(top + Vector2i(0, i), false, elevation, TBehavior.WATER)
	_player.actor.swimming = false
	_without_learning(false)


func _test_party_use() -> void:
	var at: Vector2i = _land_row(2)
	var tree: TesseraActor = _obstacle("ZzCutTree2", at + Vector2i.RIGHT, TBw2FieldEvent.Kind.CUT_TREE, TREE_SHEET)
	_map.world.place_actor(_player.actor, at, TDir.LEFT)
	var cutter: TPokemon = _party("Oshawott", "cut")
	var screen: TPartyScreen = TGameScreens.open(self, &"party", {}) as TPartyScreen
	await _frames(5)
	check(screen != null, "party use: the party screen")
	if screen == null:
		return
	check(screen.pokemon_at(0) == cutter, "party use: Oshawott in it")
	TBw2FieldMoves._use_from_party(screen, 0, "cut")
	await _frames(2)
	check(TGameScreens.any_open() and tree.visible, "party use: facing away, it cannot be used there")
	check_eq(screen.message_label.text if screen.message_label != null else tr(TBw2FieldMoves.KEY_CANT_USE), tr(TBw2FieldMoves.KEY_CANT_USE), "party use: You can't use that here.")
	_map.world.face(_player.actor, TDir.RIGHT)
	TBw2FieldMoves._use_from_party(screen, 0, "cut")
	var answered: Vector2i = await _answer(true)
	check(answered.x == 0 and answered.y >= 1, "party use: no question, who used Cut (%s)" % str(answered))
	check(await _until(func() -> bool: return not tree.visible), "party use: the tree goes")
	check(not TGameScreens.any_open(), "party use: the menus closed")
