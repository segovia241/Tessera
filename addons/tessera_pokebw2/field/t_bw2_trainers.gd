class_name TBw2Trainers
extends RefCounted
## Trainer battles from scripts: `trainerbattle_single ID[, INTRO, DEFEAT]` (also
## `trainerbattle_no_intro` and `trainerbattle_two_trainers`, which battle the first trainer). ID is
## `THIS` (or nothing) for the character talked to, whose `TBw2FieldEvent` (kind Trainer, set in the
## map editor) holds its name, team, texts and money; the name of a character on the map with one; or
## an id of the game's `FILE` (`{"TRAINER_JOEY": {"name": "Youngster Joey", "party": ["Rattata 4"],
## "money": 4, "intro": "…", "defeat": "…"}}`).
##
## Not beaten yet: its intro text (INTRO, else its own), then the battle (`TBw2WildBattle` in trainer
## mode: its team one after another, no running nor Balls, more experience, prize money); won, the
## trainer is beaten for good (`TScript.set_trainer_defeated`) and VAR_RESULT is 1; lost, the player
## blacks out. Beaten: it only says its defeat text (DEFEAT, else its own).

const FILE: String = "res://data/trainers.json"
## Frames (at 60 a second) between the "!" bubble going and the first step, and between the last
## step and the player turning: `EventTrainerEyeSub_Wait30F` and `EventTrainerEyeSub_Wait8F` count
## the field's frames, which run at 30 a second (measured on the real game: 60 and 16).
const AFTER_BUBBLE_FRAMES: int = 60
const BEFORE_TURN_FRAMES: int = 16
const THIS: String = "THIS"

static var _watching: Array[TBw2FieldEvent] = []


static func register() -> void:
	TScript.register("trainerbattle_single", battle_command)
	TScript.register("trainerbattle_no_intro", battle_no_intro_command)
	TScript.register("trainerbattle_two_trainers", battle_command)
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


## Sight: after each step of the local player, a trainer not yet beaten that sees them straight
## ahead (up to its `sight` cells, nothing in between) runs its `Spotted` script: its eye music, "!",
## it walks up to the player (`trainerapproach`), says its intro and its battle begins.
static func watch(data: TBw2FieldEvent) -> void:
	var map: TesseraMap = _map_of(data)
	if map == null or map.world == null or not is_instance_valid(data):
		return
	if not _watching.has(data):
		_watching.append(data)
	var on_step: Callable = _on_step.bind(map)
	if not map.world.step_finished.is_connected(on_step):
		map.world.step_finished.connect(on_step)


static func _on_step(actor: TActor, map: TesseraMap) -> void:
	if not is_instance_valid(map):
		return
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	if player == null or player.actor != actor or TBw2Encounters.is_busy() or TBw2WildBattle.is_running():
		return
	var scripts: TesseraMapScripts = TesseraMapScripts.of(map)
	if scripts == null or scripts.is_running() or player.player_controller.is_locked():
		return
	for data: TBw2FieldEvent in _watching.duplicate():
		if not is_instance_valid(data):
			_watching.erase(data)
		elif _map_of(data) == map and _spots(data, map, actor):
			return


## Runs the trainer's `Spotted` script when it sees the player. True when it did.
static func _spots(data: TBw2FieldEvent, map: TesseraMap, player_actor: TActor) -> bool:
	var trainer: TesseraActor = data.get_parent() as TesseraActor
	if trainer == null or trainer.actor == null or not trainer.visible or TScript.trainer_defeated(str(from_actor(trainer, map).get("key", ""))):
		return false
	if not sees(map.world, trainer.actor, player_actor.cell, data.sight):
		return false
	var event: TesseraEvent = trainer.get_node_or_null("Event") as TesseraEvent
	if event == null or not event.script_label.ends_with(":Main"):
		return false
	TesseraMapScripts.of(map).run(event.script_label.trim_suffix(":Main") + ":Spotted", trainer)
	return true


## Whether a character at `trainer` sees `cell`: straight ahead, within `sight` cells, nothing
## blocking or standing in between.
static func sees(world: TWorld, trainer: TActor, cell: Vector2i, sight: int) -> bool:
	var ahead: Vector2i = TDir.vector(trainer.facing)
	var offset: Vector2i = cell - trainer.cell
	var along: int = offset.x * ahead.x + offset.y * ahead.y
	if along < 1 or along > sight or offset != ahead * along:
		return false
	for step: int in range(1, along):
		var between: Vector2i = trainer.cell + ahead * step
		if world.grid.is_blocked(between) or world.actor_at(between) != null:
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
	var bubble: TBw2EmotionBubble = TBw2EmotionBubble.show_over(trainer, TBw2EmotionBubble.Kind.EXCLAMATION)
	var world: TWorld = ctx.map.world
	var wait: Array[int] = [-1]
	var step: Array[int] = [0]
	return func() -> bool:
		if is_instance_valid(bubble) or trainer.actor.is_moving():
			return false
		match step[0]:
			0:
				if _waited(wait, AFTER_BUBBLE_FRAMES):
					step[0] = 1
				return false
			1:
				var offset: Vector2i = player.actor.cell - trainer.actor.cell
				if absi(offset.x) + absi(offset.y) > 1 and world.try_step(trainer.actor, trainer.actor.facing, TMotion.WALK) == TCollision.NONE:
					return false
				step[0] = 2
				return false
			2:
				if not _waited(wait, BEFORE_TURN_FRAMES):
					return false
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
	var ogg: AudioStreamOggVorbis = music as AudioStreamOggVorbis
	if ogg != null:
		ogg.loop = true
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
	var map_name: String = map.scene_file_path.get_file().get_basename() if map != null else ""
	var name: String = data.trainer_name if not data.trainer_name.is_empty() else str(actor.name)
	return {"key": "%s:%s" % [map_name, actor.name], "name": name, "party": team_of(data.party),
		"intro": data.intro_text, "defeat": data.defeat_text, "money": data.money_base, "class": data.trainer_class}


## A trainer of `FILE`.
static func from_file(id: String) -> Dictionary:
	if not FileAccess.file_exists(FILE):
		return {}
	var all: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not all is Dictionary or not (all as Dictionary).get(id) is Dictionary:
		return {}
	var entry: Dictionary = (all as Dictionary)[id]
	var party: PackedStringArray = PackedStringArray()
	for item: Variant in entry.get("party", []):
		party.append(str(item))
	return {"key": id, "name": str(entry.get("name", id)), "party": team_of(party), "intro": str(entry.get("intro", "")),
		"defeat": str(entry.get("defeat", "")), "money": int(entry.get("money", TBw2WildBattle.DEFAULT_MONEY_BASE)),
		"class": str(entry.get("class", ""))}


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
	if with_intro and not intro.is_empty() and TScriptCommands.show_message(ctx, intro, false) != null:
		return TScriptCommands.then(TScriptCommands.then(TScriptCommands.wait_closed(), begin), finish)
	return TScriptCommands.then(begin, finish)


static func _start(ctx: TScriptContext, trainer: Dictionary, defeat: String) -> void:
	var player: TesseraPlayer = ctx.player()
	if player == null or ctx.map == null:
		return
	if TMessage.is_open():
		TMessage.close()
	var party: Array[TPokemon] = []
	party.assign(trainer["party"])
	var behavior: int = ctx.map.grid.behavior_at(player.actor.cell)
	var context: Dictionary = TBw2Encounters.make_context(ctx.map, behavior, TBw2EncounterTable.GRASS, false, TBw2Encounters.table_id(ctx.map))
	context["trainer"] = true
	context["trainer_name"] = str(trainer["name"])
	context["defeat_text"] = defeat
	context["money_base"] = int(trainer.get("money", TBw2WildBattle.DEFAULT_MONEY_BASE))
	context["can_run"] = false
	var trainer_class: String = str(trainer.get("class", ""))
	context["trainer_class"] = trainer_class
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
