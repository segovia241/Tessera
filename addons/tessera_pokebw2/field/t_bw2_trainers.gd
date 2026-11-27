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
const THIS: String = "THIS"


static func register() -> void:
	TScript.register("trainerbattle_single", battle_command)
	TScript.register("trainerbattle_no_intro", battle_no_intro_command)
	TScript.register("trainerbattle_two_trainers", battle_command)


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
		"intro": data.intro_text, "defeat": data.defeat_text, "money": data.money_base}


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
		"defeat": str(entry.get("defeat", "")), "money": int(entry.get("money", TBw2WildBattle.DEFAULT_MONEY_BASE))}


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
	TBw2WildBattle.last_outcome = &""
	TBw2Encounters.play(ctx.map, player, party, context, TBw2EncounterTransition.Effect.CAVE)


static func tr_text(text: Variant) -> String:
	return TScript.format_text(str(TranslationServer.translate(str(text)))) if not str(text).is_empty() else ""
