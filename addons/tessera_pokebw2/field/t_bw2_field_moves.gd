class_name TBw2FieldMoves
extends RefCounted
## Who uses a field move and whether it may be used: the rule every field move of Pokémon projects
## follows (Surf, Cut, Rock Smash, Strength, Waterfall). B2W2 looks for the first party Pokémon that
## is not an Egg and knows the move (`PokePartyHasMoveAny`, `GameData_FindPartyPkmByMove`) and asks
## for no badge (`hm_event.c`, `CheckAllowHMEvent` has no badge case in the field). With the game flag
## `FLAG_FIELD_MOVES_WITHOUT_LEARNING` on, a Pokémon that can learn it (its learnset in the battle
## Dex, level, TM, tutor or egg, as La Base de Sky's `get_pokemon_can_learn_move` /
## `compatible_with_move?` under `USE_HM_WITHOUT_LEARNING_THEM`; or B2W2's own compatibility,
## `LEARNERS_FILE`, since the newest generation dropped Cut, Strength or Rock Smash from most species)
## uses it too, without taking a move slot; one that knows it is still chosen first. A game asks for a badge or any flag per move with
## `required_flags`. Also the party screen's field move entries (`party_entries`): only the moves a
## Pokémon knows.

const SURF: String = "surf"
const CUT: String = "cut"
const ROCK_SMASH: String = "rocksmash"
const STRENGTH: String = "strength"
const WATERFALL: String = "waterfall"
## The field moves Tessera has, in the order the party screen lists them.
const MOVES: PackedStringArray = [CUT, ROCK_SMASH, STRENGTH, SURF, WATERFALL]
const KEY_USED: StringName = &"BW2_FIELD_MOVE_USED"
const KEY_CANT_USE: String = "BW2_FIELD_MOVE_CANT_USE"
const KEY_ALREADY_SURFING: String = "BW2_FIELD_MOVE_ALREADY_SURFING"
const KEY_NEED_FLAG: String = "BW2_FIELD_MOVE_NEED_BADGE"
## Move id -> the species that could learn it in B2W2 (its HM or TM, level, tutor or egg moves), made
## by `tools/pokebw2/import_field_move_learners.py` from pokebw2's `res/pokemon/<species>/data.json`.
## Part of the Pokémon module for every game, and read only here, to decide who may use a field move
## without knowing it: battle learnsets, TM compatibility and move learning do not see it.
const LEARNERS_FILE: String = "res://addons/tessera_pokebw2/field/data/field_move_learners.json"

## Move id -> a game flag that must be on before the move can be used out of battle (a badge, for
## instance `FLAG_BADGE01_GET`). None by default, as in B2W2. Surf also has `TBw2Surf.required_flag`.
static var required_flags: Dictionary[String, String] = {}
## Move id -> `func(player: TesseraPlayer) -> String`: "" when the move can be used where the player
## stands, else the translation key of why not. Moves without one are not listed in the party screen.
static var _checks: Dictionary[String, Callable] = {}
## Move id -> `func(player: TesseraPlayer, pokemon: TPokemon) -> void` (a coroutine): the move used
## from the party screen, without the question.
static var _uses: Dictionary[String, Callable] = {}
static var _learners: Dictionary = {}


static func register() -> void:
	TPartyScreen.add_field_entries(party_entries)


## Registers what a field move does from the party screen.
static func register_move(move: String, check: Callable, use: Callable) -> void:
	_checks[move] = check
	_uses[move] = use


static func is_registered(move: String) -> bool:
	return _checks.has(move) and _uses.has(move)


## Whether `pokemon` can learn `move`: its species' learnset in the battle Dex (or its forms' and
## pre-evolutions'), or the species (or its base species) could in B2W2 (`LEARNERS_FILE`).
static func can_learn(pokemon: TPokemon, move: String) -> bool:
	if pokemon == null or pokemon.egg:
		return false
	var dex_entry: BattleSpecies = pokemon.dex_species()
	if dex_entry != null and dex_entry.can_learn(move):
		return true
	var species: PackedStringArray = b2w2_learners(move)
	if species.has(pokemon.species_id()):
		return true
	return dex_entry != null and not dex_entry.base_species.is_empty() and species.has(BattleUtils.to_id(dex_entry.base_species))


## The species that could learn `move` in B2W2 (`LEARNERS_FILE`).
static func b2w2_learners(move: String) -> PackedStringArray:
	if _learners.is_empty() and FileAccess.file_exists(LEARNERS_FILE):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LEARNERS_FILE))
		if parsed is Dictionary:
			for key: Variant in (parsed as Dictionary):
				_learners[str(key)] = PackedStringArray((parsed as Dictionary)[key] as Array)
	return _learners.get(move, PackedStringArray()) as PackedStringArray


## Whether `pokemon` may use `move` on the map: it knows it, or it can learn it while
## `FLAG_FIELD_MOVES_WITHOUT_LEARNING` is on.
static func can_use(pokemon: TPokemon, move: String) -> bool:
	if pokemon == null or pokemon.egg:
		return false
	if pokemon.knows_move(move):
		return true
	return TBw2Flags.field_moves_without_learning() and can_learn(pokemon, move)


## The party Pokémon that uses `move`: the first that knows it, else (with the flag on) the first that
## can learn it; null when none.
static func user(party: TParty, move: String) -> TPokemon:
	if party == null:
		return null
	for pokemon: TPokemon in party.members:
		if pokemon != null and not pokemon.egg and pokemon.knows_move(move):
			return pokemon
	if not TBw2Flags.field_moves_without_learning():
		return null
	for pokemon: TPokemon in party.members:
		if can_learn(pokemon, move):
			return pokemon
	return null


static func flag_allows(move: String) -> bool:
	var flag_name: String = required_flags.get(move, "")
	return flag_name.is_empty() or TSave.state().flag(StringName(flag_name))


## Whether `move` may be used out of battle now: its required flag and a Pokémon to use it.
static func allowed(move: String, party: TParty = null) -> bool:
	return flag_allows(move) and user(party if party != null else TParty.current(), move) != null


## The move's name as the game shows it (the battle Dex's, English for now).
static func move_name(move: String) -> String:
	return TBw2MoveLearning.move_name(move)


## "<Pokémon> used <move>!", then the HM pose and the cut-in with the Pokémon ([TBw2FieldMove]), as
## `global_10000`'s `SystemMsg Global10000_Text_Used...`, `L_005C`, `PlayHMCutInEffect`, `L_006C`.
## `pose` false plays only the cut-in (Waterfall from the party screen, Script_8).
static func announce(player: TesseraPlayer, pokemon: TPokemon, move: String, pose: bool = true) -> void:
	if player == null or pokemon == null:
		return
	var tree: SceneTree = player.get_tree()
	await TMessage.show(tree, str(TranslationServer.translate(KEY_USED)).format({"pokemon": pokemon.display_name(), "move": move_name(move)}))
	if not is_instance_valid(player):
		return
	if pose:
		await TBw2FieldMove.use(player, pokemon)
	else:
		await TBw2FieldMove.play_cut_in(tree, pokemon)


## The party screen's field move entries of the Pokémon at `index`: each registered move it knows
## (one of its four moves), after Summary as in B2W2. A move it only can learn is never listed, also
## with `FLAG_FIELD_MOVES_WITHOUT_LEARNING` on: that rule works facing the obstacle on the map. Choosing one checks the place (`_checks`): when it cannot be used there the
## screen says why and stays open; else every menu closes and the move is used on the map.
static func party_entries(screen: TPartyScreen, index: int, entries: Array[Dictionary]) -> void:
	var pokemon: TPokemon = screen.pokemon_at(index)
	if pokemon == null or pokemon.egg:
		return
	for move: String in MOVES:
		if not is_registered(move) or not pokemon.knows_move(move):
			continue
		entries.append({"id": StringName("field_move_" + move), "text": move_name(move),
			"action": func(chosen: int) -> void: _use_from_party(screen, chosen, move)})


static func _use_from_party(screen: TPartyScreen, index: int, move: String) -> void:
	var pokemon: TPokemon = screen.pokemon_at(index)
	var player: TesseraPlayer = local_player(screen.get_tree())
	if pokemon == null or player == null or not pokemon.knows_move(move):
		screen.say(KEY_CANT_USE, pokemon)
		return
	if not flag_allows(move):
		screen.say(KEY_NEED_FLAG, pokemon)
		return
	var reason: String = str(_checks[move].call(player))
	if not reason.is_empty():
		screen.say(reason, pokemon)
		return
	TGameScreens.close_all()
	var tree: SceneTree = player.get_tree()
	while TGameScreens.any_open():
		await tree.process_frame
	if is_instance_valid(player):
		await _uses[move].call(player, pokemon)


## The player of this game on the current map, or null.
static func local_player(tree: SceneTree) -> TesseraPlayer:
	var scene: Node = tree.current_scene if tree != null else null
	if scene == null:
		return null
	var map: TesseraMap = scene as TesseraMap
	if map == null:
		for node: Node in scene.find_children("*", "TesseraMap", true, false):
			map = node as TesseraMap
			break
	return TBw2Encounters.local_player(map) if map != null else null
