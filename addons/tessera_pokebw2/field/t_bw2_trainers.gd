class_name TBw2Trainers
extends RefCounted
## Trainer battles from scripts: `trainerbattle_single ID[, INTRO, DEFEAT]` (also
## `trainerbattle_no_intro`), and `trainerbattle_two_trainers ID, ID`: two trainers at once in a
## double battle, as B2W2 when two see the player (each one's intro, one after the other; one already
## beaten leaves the other to battle alone). ID is
## `THIS` (or nothing) for the character talked to, whose `TBw2FieldEvent` (kind Trainer, set in the
## map editor) holds its name, team, texts and money, or names a trainer of the project
## (`trainer_id`); the name of a character on the map with one; or the id of a trainer of the
## project: `DIR/<id>.json` (the editor's Trainers module) or, for older projects, an entry of
## `FILE`. A trainer file:
## `{"name": "Youngster Joey", "class": "youngster", "double": false, "money": 4, "messages":
## {"BEFORE_BATTLE": "TRAINER_YOUNGSTER_JOEY_BEFORE_BATTLE", "ON_DEFEAT": ...}, "party": [...]}`:
## `messages` names each line's key in the game's texts (before the battle, on its first damage, on
## sending its last Pokémon, when that one falls under half its HP, on losing; the intro and defeat
## texts are those of BEFORE_BATTLE and ON_DEFEAT, older files' `intro` and `defeat` otherwise); each Pokémon of `party` is "Species level" or, as B2W2's trainer
## Pokémon (`res/trainers/data`), `{"species", "level", "item", "ability", "gender", "difficulty",
## "moves", "gigantamax", "tera_type", "evs"}` (`pokemon_from`). `double`, as the character's `double_battle`,
## battles two Pokémon at once. `mechanic` (not in B2W2): "mega", "zmove", "dynamax" or
## "terastallize", used by its Pokémon the first time they can (`TBw2WildAI`); "dynamax" and
## "terastallize" also allow that mechanic in its battle without the game flags
## (`FLAG_BATTLE_DYNAMAX`, `FLAG_BATTLE_TERA`). Primal Reversion needs nothing: the Orb held does it.
##
## Not beaten yet: its intro text (INTRO, else its own), then the battle (`TBw2WildBattle` in trainer
## mode: its team one after another, no running nor Balls, more experience, prize money); won, the
## trainer is beaten for good (`TScript.set_trainer_defeated`) and VAR_RESULT is 1; lost, the player
## blacks out. Beaten: it only says its defeat text (DEFEAT, else its own).

const FILE: String = "res://data/trainers.json"
## The project's trainers, one file each (`<id>.json`).
const DIR: String = "res://data/trainers"
## Frames (at 60 a second) between the last step and the player turning: `EventTrainerEyeSub_Wait8F`
## counts the field's frames, which run at 30 a second (measured on the real game: 16).
const BEFORE_TURN_FRAMES: int = 16
## B2W2's pause between the "!" bubble going and the first step: `EventTrainerEyeSub_Wait30F`, 30
## of the field's frames (measured on the real game: 60 at 60 a second, 1 s).
const B2W2_AFTER_BUBBLE_FRAMES: int = 60
const THIS: String = "THIS"

## Frames (at 60 a second) a trainer that spotted the player stands after the "!" bubble goes,
## before it walks: shorter than B2W2's (`B2W2_AFTER_BUBBLE_FRAMES`), the owner's choice; a game
## can set it (B2W2_AFTER_BUBBLE_FRAMES for the original's pause).
static var after_bubble_frames: int = 15

static var _watching: Array[TBw2FieldEvent] = []
## The other half of the double battle trainer that just spotted the player, walking up with it.
static var _walking_pair: TesseraActor = null
## A second trainer that saw the player with the first: it comes after the first's intro.
static var _second: TesseraActor = null


static func register() -> void:
	TScript.register("trainerbattle_single", battle_command)
	TScript.register("trainerbattle_no_intro", battle_no_intro_command)
	TScript.register("trainerbattle_two_trainers", two_trainers_command)
	TScript.register("trainerapproach", approach_command)


## The trainer an ID names for a script: {key, name, party (Array[TPokemon]), intro, defeat, money};
## empty when there is none.
static func find(ctx: TScriptContext, id: String) -> Dictionary:
	var clean: String = id.strip_edges()
	if clean.is_empty() or clean == THIS or (ctx.target != null and clean == str(ctx.target.name)):
		return from_actor(ctx.target, ctx.map)
	if ctx.map != null:
		var node: Node = ctx.map.find_child(clean, true, false)
		if node is TesseraActor:
			return from_actor(node as TesseraActor, ctx.map)
	return from_file(clean)


## `from_actor`, for tests.
static func find_for_test(map: TesseraMap, actor: TesseraActor) -> Dictionary:
	return from_actor(actor, map)


## Sight: after each step of the local player, and when a trainer turns while the player stands
## still, a trainer not yet beaten that sees them straight ahead (up to its `sight` cells, nothing in
## between) runs its `Spotted` script: its eye music, "!", it walks up to the player
## (`trainerapproach`), says its intro and its battle begins. B2W2 checks every frame the player is
## free (`EventTrainerEye_CheckAll` in `FieldEventProvider_Grid_CheckForEvent`, before and apart
## from the step checks), so a trainer looking around spots a player who waits in its line.
static func watch(data: TBw2FieldEvent) -> void:
	var map: TesseraMap = _map_of(data)
	if map == null or map.world == null or not is_instance_valid(data):
		return
	if not _watching.has(data):
		_watching.append(data)
	var on_step: Callable = _on_world_step.bind(map.get_instance_id())
	if not map.world.step_finished.is_connected(on_step):
		map.world.step_finished.connect(on_step)
	var on_turn: Callable = _on_world_turn.bind(map.get_instance_id())
	if not map.world.turned.is_connected(on_turn):
		map.world.turned.connect(on_turn)


## The world's signals carry the map by its instance id: the world may outlive the map (a
## multiplayer host keeps the world of a map nobody shows), and a freed map bound to a signal fails
## to convert before a handler can check it.
static func _on_world_step(actor: TActor, map_id: int) -> void:
	var map: TesseraMap = _live_map(map_id)
	if map != null:
		_on_step(actor, map)


static func _on_world_turn(actor: TActor, dir: int, map_id: int) -> void:
	var map: TesseraMap = _live_map(map_id)
	if map != null:
		_on_turn(actor, dir, map)


static func _live_map(map_id: int) -> TesseraMap:
	var map: TesseraMap = instance_from_id(map_id) as TesseraMap if is_instance_id_valid(map_id) else null
	return map if map != null and map.is_inside_tree() else null


## A watching trainer turned: it may face a player who stands still in its line.
static func _on_turn(actor: TActor, _dir: int, map: TesseraMap) -> void:
	if not is_instance_valid(map) or actor.is_player:
		return
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	if player == null or player.actor == null or player.actor.is_moving():
		return
	_on_step(player.actor, map)


static func _on_step(actor: TActor, map: TesseraMap) -> void:
	if not is_instance_valid(map):
		return
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	if player == null or player.actor != actor or TBw2Encounters.is_busy() or TBw2WildBattle.is_running():
		return
	var scripts: TesseraMapScripts = TesseraMapScripts.of(map)
	if scripts == null or scripts.is_running() or player.player_controller.is_locked():
		return
	_prune()
	for data: TBw2FieldEvent in _watching.duplicate():
		if _map_of(data) == map and _spots(data, map, actor):
			return


## Drops the trainers of maps already freed (a warp, even to the same map, frees the old map's
## characters): a typed loop over them would fail.
static func _prune() -> void:
	for i: int in range(_watching.size() - 1, -1, -1):
		if not is_instance_valid(_watching[i]):
			_watching.remove_at(i)


## Runs the trainer's `Spotted` script when it sees the player. True when it did. As B2W2's
## `EventTrainerEye_CheckAll`: a double battle trainer only battles a player with two Pokémon able
## to fight, and brings its pair along (`_walking_pair`); a single one seen together with another,
## by a player with two able, is followed by it (`_second`, two trainers at once).
static func _spots(data: TBw2FieldEvent, map: TesseraMap, player_actor: TActor) -> bool:
	var trainer: TesseraActor = data.get_parent() as TesseraActor
	if not _can_spot(data, map, player_actor):
		return false
	var event: TesseraEvent = trainer.get_node_or_null("Event") as TesseraEvent
	if event == null or not event.script_label.ends_with(":Main"):
		return false
	var able: int = TParty.current().able_count()
	var found: Dictionary = from_actor(trainer, map)
	if bool(found.get("double", false)) and able < 2:
		return false
	_walking_pair = null
	_second = null
	var other: TBw2FieldEvent = pair_of(data)
	if other != null:
		_walking_pair = other.get_parent() as TesseraActor
	elif able >= 2 and not bool(found.get("double", false)):
		for candidate: TBw2FieldEvent in _watching:
			if candidate == data or not is_instance_valid(candidate) or _map_of(candidate) != map or pair_of(candidate) != null:
				continue
			var candidate_actor: TesseraActor = candidate.get_parent() as TesseraActor
			if _can_spot(candidate, map, player_actor) and not bool(from_actor(candidate_actor, map).get("double", false)):
				_second = candidate_actor
				break
	TesseraMapScripts.of(map).run(event.script_label.trim_suffix(":Main") + ":Spotted", trainer)
	return true


## Whether a trainer not yet beaten, on the map and shown, sees the player.
static func _can_spot(data: TBw2FieldEvent, map: TesseraMap, player_actor: TActor) -> bool:
	var trainer: TesseraActor = data.get_parent() as TesseraActor
	if trainer == null or trainer.actor == null or not trainer.visible or TScript.trainer_defeated(str(from_actor(trainer, map).get("key", ""))):
		return false
	return sees(map.world, trainer.actor, player_actor.cell, data.sight)


## Whether a character at `trainer` sees `cell`: straight ahead, within `sight` cells, nothing
## blocking or standing in between (another player, a ghost, does not hide anything, nor does a
## Pokémon walking behind its trainer, `TActor.follower`, which the player also walks through).
static func sees(world: TWorld, trainer: TActor, cell: Vector2i, sight: int) -> bool:
	var ahead: Vector2i = TDir.vector(trainer.facing)
	var offset: Vector2i = cell - trainer.cell
	var along: int = offset.x * ahead.x + offset.y * ahead.y
	if along < 1 or along > sight or offset != ahead * along:
		return false
	for step: int in range(1, along):
		var between: Vector2i = trainer.cell + ahead * step
		if world.grid.is_blocked(between):
			return false
		for other: TActor in world.occupants(between):
			if other != trainer and not other.ghost and not other.follower and other.footprint_has(other.cell, between):
				return false
	return true


## `trainerapproach`: a trainer that spotted the player comes to battle, as B2W2's trainer eye event
## (`event_trainer_eye.c`, after the class's eye music starts, `TrainerBGMPlayPush`): the "!" bubble
## over it (`TBw2EmotionBubble`), half a second, then it walks up one cell at a time until it stands
## next to the player, 16 frames, and the player turns to it.
static func approach_command(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	var trainer: TesseraActor = ctx.target
	var player: TesseraPlayer = ctx.player()
	if trainer == null or player == null or ctx.map == null:
		return null
	play_eye_music(ctx.map.get_tree(), from_actor(trainer, ctx.map))
	var offset: Vector2i = player.actor.cell - trainer.actor.cell
	var steps: int = absi(offset.x) + absi(offset.y) - 1
	var first: Callable = _approach(ctx.map, trainer, player, -1, true)
	var pair: TesseraActor = _walking_pair
	_walking_pair = null
	if pair == null or not is_instance_valid(pair):
		return first
	var second: Callable = _approach(ctx.map, pair, player, steps, false)
	var done: Array[bool] = [false, false]
	return func() -> bool:
		if not done[0]:
			done[0] = first.call()
		if not done[1]:
			done[1] = second.call()
		return done[0] and done[1]


## One trainer coming to battle: the "!" over it, a pause, then it walks up `steps` cells (-1: until
## it stands next to the player), 16 frames, and the player turns to it when `turn_player`. Its
## movement range (`TActor.walk_area`, the map's wander range: 0 for a trainer that only looks
## around) does not hold it back, as in pokeemerald and B2W2, where the range only bounds random
## walking; it is put back after each step.
static func _approach(map: TesseraMap, trainer: TesseraActor, player: TesseraPlayer, steps: int, turn_player: bool) -> Callable:
	var bubble: int = TBw2EmotionBubble.show_over(trainer, TBw2EmotionBubble.Kind.EXCLAMATION).get_instance_id()
	var world: TWorld = map.world
	var wait: Array[int] = [-1]
	var step: Array[int] = [0]
	var left: Array[int] = [steps]
	var area: Vector2i = trainer.actor.walk_area
	return func() -> bool:
		if is_instance_id_valid(bubble) or trainer.actor.is_moving():
			return false
		match step[0]:
			0:
				if _waited(wait, after_bubble_frames):
					step[0] = 1
				return false
			1:
				var offset: Vector2i = player.actor.cell - trainer.actor.cell
				var walk: bool = left[0] > 0 if left[0] >= 0 else absi(offset.x) + absi(offset.y) > 1
				trainer.actor.walk_area = Vector2i(-1, -1)
				var walked: bool = walk and world.try_step(trainer.actor, trainer.actor.facing, TMotion.WALK) == TCollision.NONE
				trainer.actor.walk_area = area
				if walked:
					left[0] -= 1
					return false
				step[0] = 2
				return false
			2:
				if not _waited(wait, BEFORE_TURN_FRAMES):
					return false
				if turn_player:
					world.face(player.actor, TDir.opposite(trainer.actor.facing))
				return true
		return true


## Counts frames in `wait` (-1 when not counting); true once `frames` went by, ready for the next.
static func _waited(wait: Array[int], frames: int) -> bool:
	wait[0] += 1
	if wait[0] < frames:
		return false
	wait[0] = -1
	return true


## Plays the eye music of the trainer's class (`TBw2TrainerClasses`), keeping the field's music to
## give back after the battle, as B2W2 pushes it (`TrainerBGMPlayPush`).
static func play_eye_music(tree: SceneTree, trainer: Dictionary) -> void:
	var music: AudioStream = TBw2TrainerClasses.eye_music(str(trainer.get("class", "")))
	if music == null or tree == null:
		return
	TBw2WildBattle.keep_field_music(TMapMusic.current())
	TMapMusic.play(tree, music)


static func _map_of(node: Node) -> TesseraMap:
	var at: Node = node
	while at != null and not at is TesseraMap:
		at = at.get_parent()
	return at as TesseraMap


## A trainer set on a character (its `Pokemon` component of kind Trainer).
static func from_actor(actor: TesseraActor, map: TesseraMap) -> Dictionary:
	if actor == null:
		return {}
	var data: TBw2FieldEvent = actor.get_node_or_null("Pokemon") as TBw2FieldEvent
	if data == null or data.kind != TBw2FieldEvent.Kind.TRAINER:
		return {}
	var holder: TBw2FieldEvent = data
	var other: TBw2FieldEvent = pair_of(data)
	if data.party.is_empty() and data.trainer_id.is_empty() and other != null:
		holder = other
	var holder_actor: Node = holder.get_parent()
	var map_name: String = map.scene_file_path.get_file().get_basename() if map != null else ""
	if not holder.trainer_id.is_empty():
		var chosen: Dictionary = from_file(holder.trainer_id)
		if not chosen.is_empty():
			chosen["key"] = "%s:%s" % [map_name, holder_actor.name]
			chosen["double"] = bool(chosen["double"]) or other != null
			return chosen
	var name: String = holder.trainer_name if not holder.trainer_name.is_empty() else str(holder_actor.name)
	return {"key": "%s:%s" % [map_name, holder_actor.name], "name": name, "party": team_of(holder.party),
		"intro": data.intro_text, "defeat": holder.defeat_text, "money": holder.money_base, "class": holder.trainer_class,
		"double": holder.double_battle or other != null}


## The other half of a double battle trainer (`TBw2FieldEvent.pair`), or null.
static func pair_of(data: TBw2FieldEvent) -> TBw2FieldEvent:
	if data == null or data.pair.is_empty():
		return null
	var actor: Node = data.get_parent().get_node_or_null(data.pair) if data.get_parent() != null else null
	var other: TBw2FieldEvent = actor.get_node_or_null("Pokemon") as TBw2FieldEvent if actor != null else null
	return other if other != null and other.kind == TBw2FieldEvent.Kind.TRAINER else null


## A trainer of `FILE`.
static func from_file(id: String) -> Dictionary:
	var entry: Dictionary = data_of(id)
	if entry.is_empty():
		return {}
	var messages: Dictionary = entry.get("messages", {}) as Dictionary
	var intro_key: String = str(messages.get("BEFORE_BATTLE", ""))
	var defeat_key: String = str(messages.get("ON_DEFEAT", ""))
	return {"key": id, "name": str(entry.get("name", id)), "party": party_of(entry.get("party", []) as Array, id),
		"intro": str(TranslationServer.translate(intro_key)) if not intro_key.is_empty() else str(entry.get("intro", "")),
		"defeat": str(TranslationServer.translate(defeat_key)) if not defeat_key.is_empty() else str(entry.get("defeat", "")),
		"messages": messages, "money": int(entry.get("money", TBw2WildBattle.DEFAULT_MONEY_BASE)),
		"class": str(entry.get("class", "")), "double": bool(entry.get("double", false)),
		"mechanic": str(entry.get("mechanic", ""))}


## The trainer `id` of the project as written: `DIR/<id>.json`, else its entry of `FILE`; empty when
## there is none.
static func data_of(id: String) -> Dictionary:
	var file: String = DIR.path_join(id + ".json")
	if not id.is_empty() and FileAccess.file_exists(file):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
		return parsed as Dictionary if parsed is Dictionary else {}
	if not FileAccess.file_exists(FILE):
		return {}
	var all: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not all is Dictionary or not (all as Dictionary).get(id) is Dictionary:
		return {}
	return (all as Dictionary)[id]


## A trainer's Pokémon from its `party` (each "Species level" or a Pokémon's fields); `p_seed` makes
## what is left to chance (nature, an ability or gender not set) the same every battle, as B2W2
## draws them from the trainer's data.
static func party_of(entries: Array, p_seed: String) -> Array[TPokemon]:
	var out: Array[TPokemon] = []
	for i: int in entries.size():
		var entry: Variant = entries[i]
		var pokemon: TPokemon = null
		if entry is Dictionary:
			pokemon = pokemon_from(entry as Dictionary, "%s:%d" % [p_seed, i])
		else:
			var team: Array[TPokemon] = team_of(PackedStringArray([str(entry)]))
			pokemon = team[0] if not team.is_empty() else null
		if pokemon != null:
			out.append(pokemon)
	return out


## A trainer's Pokémon from its fields, as B2W2's trainer Pokémon: species and level; `item` held;
## `ability` (an ability id; empty: one of the species' own); `gender` ("M", "F"; empty: by its
## ratio); `difficulty` 0 to 255, every IV being difficulty × 31 / 255 (`TrainerData` in B2W2; when
## missing the IVs are left as drawn); `moves` (up to four; none: the last four it learns by its
## level); `gigantamax` (true: its Gigantamax form when it Dynamaxes, if the species has one);
## `tera_type` (the type it Terastallizes into; empty: its first type); `evs` (stat to effort
## values, "hp", "atk", "def", "spa", "spd", "spe", 0 to 252). Null for an unknown species.
static func pokemon_from(entry: Dictionary, p_seed: String) -> TPokemon:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(p_seed)
	var pokemon: TPokemon = TPokemon.create(str(entry.get("species", "")), clampi(int(entry.get("level", 5)), 1, 100), rng)
	if pokemon == null:
		return null
	pokemon.item = str(entry.get("item", ""))
	var ability: String = str(entry.get("ability", ""))
	if not ability.is_empty():
		pokemon.ability = ability
	var gender: String = str(entry.get("gender", ""))
	if gender in ["M", "F"] and pokemon.gender in ["M", "F"]:
		pokemon.gender = gender
	if entry.has("difficulty"):
		var iv: int = floori(clampi(int(entry["difficulty"]), 0, 255) * TPokemon.MAX_IV / 255.0)
		for stat_name: String in TPokemon.STATS:
			pokemon.ivs[stat_name] = iv
	var moves: PackedStringArray = PackedStringArray()
	for move: Variant in entry.get("moves", []) as Array:
		if not str(move).is_empty() and moves.size() < 4:
			moves.append(str(move))
	if not moves.is_empty():
		pokemon.moves = moves
	pokemon.gigantamax = bool(entry.get("gigantamax", false))
	var evs: Variant = entry.get("evs", {})
	if evs is Dictionary:
		for stat_name: String in TPokemon.STATS:
			if (evs as Dictionary).has(stat_name):
				pokemon.evs[stat_name] = clampi(int((evs as Dictionary)[stat_name]), 0, 252)
	var tera: String = str(entry.get("tera_type", ""))
	if not tera.is_empty():
		pokemon.tera_type = tera
	pokemon.restore_pp()
	pokemon.hp = pokemon.max_hp()
	return pokemon


## Pokémon from "Species level" entries (unknown species are left out).
static func team_of(entries: PackedStringArray) -> Array[TPokemon]:
	var out: Array[TPokemon] = []
	for entry: String in entries:
		var parts: PackedStringArray = entry.strip_edges().rsplit(" ", true, 1)
		var level: int = parts[1].to_int() if parts.size() > 1 and parts[1].is_valid_int() else 5
		var pokemon: TPokemon = TPokemon.create(parts[0], clampi(level, 1, 100))
		if pokemon != null:
			out.append(pokemon)
	return out


## A trainer's lines said during the battle (FIRST_DAMAGE, LAST_POKEMON_SENT, LAST_POKEMON_LOW_HP),
## translated, the empty ones left out.
static func battle_lines(trainer: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var messages: Dictionary = trainer.get("messages", {}) as Dictionary
	for event: String in ["FIRST_DAMAGE", "LAST_POKEMON_SENT", "LAST_POKEMON_LOW_HP"]:
		var key: String = str(messages.get(event, ""))
		if key.is_empty():
			continue
		var text: String = str(TranslationServer.translate(key))
		if not text.is_empty() and text != key:
			out[event] = text
	return out


static func battle_command(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	return _battle(ctx, a, true)


static func battle_no_intro_command(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	return _battle(ctx, a, false)


static func _battle(ctx: TScriptContext, a: PackedStringArray, with_intro: bool) -> Variant:
	var trainer: Dictionary = find(ctx, TScriptCommands.arg(a, 0))
	TScript.set_var(TScript.RESULT, 0)
	if trainer.is_empty() or (trainer["party"] as Array).is_empty():
		ctx.fail("trainerbattle: no trainer '%s' (a Trainer on the character, its name, or %s)" % [TScriptCommands.arg(a, 0), FILE])
		return null
	var intro: String = TScriptCommands.text_of(ctx, TScriptCommands.arg(a, 1)) if not TScriptCommands.arg(a, 1).is_empty() else tr_text(trainer["intro"])
	var defeat: String = TScriptCommands.text_of(ctx, TScriptCommands.arg(a, 2)) if not TScriptCommands.arg(a, 2).is_empty() else tr_text(trainer["defeat"])
	if TScript.trainer_defeated(str(trainer["key"])):
		if defeat.is_empty() or TScriptCommands.show_message(ctx, defeat, false) == null:
			return null
		return TScriptCommands.wait_closed()
	var second_actor: TesseraActor = _second
	_second = null
	if with_intro and second_actor != null and is_instance_valid(second_actor) and ctx.map != null:
		var second: Dictionary = from_actor(second_actor, ctx.map)
		if not second.is_empty() and not (second["party"] as Array).is_empty():
			return _battle_spotted_two(ctx, trainer, intro, second, second_actor)
	var pair_intro: String = ""
	var holder: TBw2FieldEvent = ctx.target.get_node_or_null("Pokemon") as TBw2FieldEvent if ctx.target != null else null
	var other: TBw2FieldEvent = pair_of(holder)
	if with_intro and other != null and TScriptCommands.arg(a, 1).is_empty():
		pair_intro = tr_text(other.intro_text)
	var started: Array[int] = [-1]
	var begin: Callable = func() -> bool:
		if started[0] < 0:
			started[0] = 0
			_start(ctx, trainer, defeat)
		if TBw2Encounters.is_busy() or TBw2WildBattle.is_running():
			started[0] = 1
			return false
		return started[0] == 1 or TBw2WildBattle.last_outcome != &""
	var finish: Callable = func() -> bool:
		if TBw2WildBattle.last_outcome == TBw2WildEngine.OUTCOME_WON:
			TScript.set_trainer_defeated(str(trainer["key"]), true)
			TScript.set_var(TScript.RESULT, 1)
		return true
	if ctx.map != null:
		play_eye_music(ctx.map.get_tree(), trainer)
	var steps: Callable = TScriptCommands.then(begin, finish)
	if not pair_intro.is_empty():
		steps = TScriptCommands.then(_say_step(ctx, pair_intro), steps)
	if with_intro and not intro.is_empty():
		steps = TScriptCommands.then(_say_step(ctx, intro), steps)
	return steps


## Two trainers that saw the player at once (B2W2's `TRAINER_CLASH_TWO_TRAINERS`, global script
## 3000's second case): the first's intro, the second's eye music, its "!" and walk up, its intro,
## then the battle against both; won, both are beaten.
static func _battle_spotted_two(ctx: TScriptContext, first: Dictionary, intro: String, second: Dictionary, second_actor: TesseraActor) -> Variant:
	var started: Array[int] = [-1]
	var begin: Callable = func() -> bool:
		if started[0] < 0:
			started[0] = 0
			_start(ctx, first, tr_text(first["defeat"]), second)
		if TBw2Encounters.is_busy() or TBw2WildBattle.is_running():
			started[0] = 1
			return false
		return started[0] == 1 or TBw2WildBattle.last_outcome != &""
	var finish: Callable = func() -> bool:
		if TBw2WildBattle.last_outcome == TBw2WildEngine.OUTCOME_WON:
			TScript.set_trainer_defeated(str(first["key"]), true)
			TScript.set_trainer_defeated(str(second["key"]), true)
			TScript.set_var(TScript.RESULT, 1)
		return true
	var approach: Array[Callable] = [Callable()]
	var comes: Callable = func() -> bool:
		if not approach[0].is_valid():
			play_eye_music(ctx.map.get_tree(), second)
			approach[0] = _approach(ctx.map, second_actor, ctx.player(), -1, true)
		return approach[0].call()
	var steps: Callable = TScriptCommands.then(begin, finish)
	var second_intro: String = tr_text(second["intro"])
	if not second_intro.is_empty():
		steps = TScriptCommands.then(_say_step(ctx, second_intro), steps)
	steps = TScriptCommands.then(comes, steps)
	if not intro.is_empty():
		steps = TScriptCommands.then(_say_step(ctx, intro), steps)
	return steps


static func two_trainers_command(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var first: Dictionary = find(ctx, TScriptCommands.arg(a, 0))
	var second: Dictionary = find(ctx, TScriptCommands.arg(a, 1))
	if first.is_empty() or second.is_empty() or (second["party"] as Array).is_empty():
		return _battle(ctx, PackedStringArray([TScriptCommands.arg(a, 0)]), true)
	var first_beaten: bool = TScript.trainer_defeated(str(first["key"]))
	var second_beaten: bool = TScript.trainer_defeated(str(second["key"]))
	if first_beaten != second_beaten:
		return _battle(ctx, PackedStringArray([TScriptCommands.arg(a, 1 if first_beaten else 0)]), true)
	if first_beaten or (first["party"] as Array).is_empty():
		return _battle(ctx, PackedStringArray([TScriptCommands.arg(a, 0)]), true)
	TScript.set_var(TScript.RESULT, 0)
	var started: Array[int] = [-1]
	var begin: Callable = func() -> bool:
		if started[0] < 0:
			started[0] = 0
			_start(ctx, first, tr_text(first["defeat"]), second)
		if TBw2Encounters.is_busy() or TBw2WildBattle.is_running():
			started[0] = 1
			return false
		return started[0] == 1 or TBw2WildBattle.last_outcome != &""
	var finish: Callable = func() -> bool:
		if TBw2WildBattle.last_outcome == TBw2WildEngine.OUTCOME_WON:
			TScript.set_trainer_defeated(str(first["key"]), true)
			TScript.set_trainer_defeated(str(second["key"]), true)
			TScript.set_var(TScript.RESULT, 1)
		return true
	if ctx.map != null:
		play_eye_music(ctx.map.get_tree(), first)
	var steps: Callable = TScriptCommands.then(begin, finish)
	for trainer: Dictionary in [second, first]:
		var intro: String = tr_text(trainer["intro"])
		if not intro.is_empty():
			steps = TScriptCommands.then(_say_step(ctx, intro), steps)
	return steps


## A script step that shows `text` and is done once it is closed.
static func _say_step(ctx: TScriptContext, text: String) -> Callable:
	var shown: Array[bool] = [false]
	return func() -> bool:
		if not shown[0]:
			shown[0] = true
			if TScriptCommands.show_message(ctx, text, false) == null:
				return true
			return false
		return not TMessage.is_open()


## Starts the battle against `trainer` (and `partner`, a second trainer battling with it).
static func _start(ctx: TScriptContext, trainer: Dictionary, defeat: String, partner: Dictionary = {}) -> void:
	var player: TesseraPlayer = ctx.player()
	if player == null or ctx.map == null:
		return
	if TMessage.is_open():
		TMessage.close()
	var party: Array[TPokemon] = []
	party.assign(trainer["party"])
	party = TBw2Randomizer.trainer_team(party, str(trainer.get("key", "")))
	if not partner.is_empty():
		var second: Array[TPokemon] = []
		second.assign(partner["party"])
		party.append_array(TBw2Randomizer.trainer_team(second, str(partner.get("key", ""))))
	var behavior: int = ctx.map.grid.behavior_at(player.actor.cell)
	var context: Dictionary = TBw2Encounters.make_context(ctx.map, behavior, TBw2EncounterTable.GRASS, false, TBw2Encounters.table_id(ctx.map))
	context["trainer"] = true
	context["trainer_key"] = str(trainer.get("key", ""))
	context["trainer_name"] = tr_text(trainer["name"])
	context["defeat_text"] = defeat
	context["battle_lines"] = battle_lines(trainer)
	context["money_base"] = int(trainer.get("money", TBw2WildBattle.DEFAULT_MONEY_BASE))
	context["can_run"] = false
	context["double"] = bool(trainer.get("double", false))
	if not partner.is_empty():
		context["double"] = true
		context["partner_name"] = tr_text(partner["name"])
		context["partner_class"] = str(partner.get("class", ""))
		context["partner_count"] = (partner["party"] as Array).size()
		context["partner_defeat_text"] = tr_text(partner["defeat"])
		context["partner_money_base"] = int(partner.get("money", TBw2WildBattle.DEFAULT_MONEY_BASE))
	var trainer_class: String = str(trainer.get("class", ""))
	context["trainer_class"] = trainer_class
	var mechanic: String = str(trainer.get("mechanic", ""))
	if TBw2WildAI.MECHANICS.has(mechanic):
		context["foe_mechanic"] = mechanic
		if mechanic == TBw2WildAI.DYNAMAX:
			context["dynamax"] = true
		elif mechanic == TBw2WildAI.TERASTALLIZE:
			context["terastal"] = true
	if TBw2TrainerClasses.battle_music(trainer_class) != null:
		context["music"] = TBw2TrainerClasses.battle_music(trainer_class)
	if TBw2TrainerClasses.victory_music(trainer_class) != null:
		context["victory_music"] = TBw2TrainerClasses.victory_music(trainer_class)
	TBw2WildBattle.last_outcome = &""
	TBw2Encounters.play(ctx.map, player, party, context, transition_for(context))


## The screen effect of a trainer battle, as `EventBattleCall_DecideEnvTrainer`: outdoors B2W2's
## model 5 (`TRAINER`), in caves and buildings the screen breaking in cells (`CAVE`).
static func transition_for(context: Dictionary) -> TBw2EncounterTransition.Effect:
	var environment: String = str(context.get("environment", ""))
	if environment == "cave" or environment == "indoor":
		return TBw2EncounterTransition.Effect.CAVE
	return TBw2EncounterTransition.Effect.TRAINER


static func tr_text(text: Variant) -> String:
	return TScript.format_text(str(TranslationServer.translate(str(text)))) if not str(text).is_empty() else ""
