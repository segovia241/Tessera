class_name TBw2FieldEvents
extends RefCounted
## The scripts of `TBw2FieldEvent` characters and the commands they use: `finditem` (the runtime's)
## for item balls and hidden items, `berrytree(item, quantity, key)` for berry trees (its berries
## once a day), `setwildbattle(species, level)` and `dowildbattle` for static Pokémon (the wild
## battle with its transition; won or caught, the character goes away through its flag), and
## `raidbattle(species, level[, gmax])`: the same wild battle as a raid (`TBw2WildBattle` context
## `raid`), the Pokémon Dynamaxed for the whole battle, Gigantamaxed with `gmax` when it can be.
## In both the species may be the id of a wild Pokémon of the project, `WILD_DIR/<id>.json`, written
## as a trainer's Pokémon (`TBw2Trainers.pokemon_from`: species, level, held item, ability, moves,
## difficulty, Gigantamax factor, Tera type, EVs): a Groudon holding the Red Orb, a raid boss with its
## own moves. The level argument is then left out.
@warning_ignore_start("integer_division")

const PROGRAM_PREFIX: String = "bw2-event://"
const BERRY_TEXT_PREFIX: String = "bw2_berry_day_"
const KEY_BERRY_EMPTY: StringName = &"BW2_BERRY_TREE_EMPTY"
const SECONDS_PER_DAY: int = 86400
const GMAX_ARG: String = "gmax"
## The project's wild Pokémon with fields of their own, one file each (`<id>.json`).
const WILD_DIR: String = "res://data/wild"

static var _wild_species: String = ""
static var _wild_level: int = 0


static func register() -> void:
	TScript.register("setwildbattle", set_wild_battle)
	TScript.register("dowildbattle", do_wild_battle)
	TScript.register("raidbattle", raid_battle)
	TScript.register("berrytree", berry_tree)


## The script of a field event, with its label `Main`.
static func source(event: TBw2FieldEvent) -> String:
	var body: String = ""
	match event.kind:
		TBw2FieldEvent.Kind.ITEM, TBw2FieldEvent.Kind.HIDDEN_ITEM:
			body = "finditem(%s, %d)" % [event.item, event.quantity]
		TBw2FieldEvent.Kind.BERRY_TREE:
			body = "berrytree(%s, %d, %s)" % [event.item, event.quantity, str(event.get_path()).md5_text().substr(0, 12)]
		TBw2FieldEvent.Kind.TRAINER:
			return "script Main {\n\tlock\n\tfaceplayer\n\ttrainerbattle_single(THIS)\n\trelease\n}\n" \
				+ "script Spotted {\n\tlock\n\ttrainerapproach\n\ttrainerbattle_single(THIS)\n\trelease\n}\n"
		TBw2FieldEvent.Kind.CUT_TREE:
			body = "lock\n\t%s\n\trelease" % TBw2Obstacles.COMMAND_CUT
		TBw2FieldEvent.Kind.ROCK_SMASH:
			body = "lock\n\t%s\n\trelease" % TBw2Obstacles.COMMAND_ROCK_SMASH
		TBw2FieldEvent.Kind.STRENGTH_BOULDER:
			body = "lock\n\t%s\n\trelease" % TBw2Obstacles.COMMAND_STRENGTH
		TBw2FieldEvent.Kind.STATIC:
			body = "lock\n\tfaceplayer\n\tsetwildbattle(%s, %d)\n\tdowildbattle\n\trelease" % [event.species, event.level]
	return "script Main {\n\t%s\n}\n" % body


static func set_wild_battle(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	_wild_species = TScriptCommands.arg(a, 0)
	_wild_level = int(TScriptCommands.arg(a, 1, "5"))
	return null


## Starts the wild battle `setwildbattle` set up and waits for it; VAR_RESULT is 1 when it was won
## or the Pokémon caught, and then the talked-to character goes away.
static func do_wild_battle(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	var wild: TPokemon = wild_from(_wild_species, _wild_level)
	if wild != null:
		wild = TBw2Randomizer.gift(wild, "static|" + (ctx.map.scene_file_path if ctx.map != null else ""))
	return _play_wild(ctx, "dowildbattle", wild, _wild_species, {})


## A raid against `species` at `level` (the third argument `gmax`: its Gigantamax form when its
## species has one); VAR_RESULT and the talked-to character as `dowildbattle`.
static func raid_battle(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var species: String = TScriptCommands.arg(a, 0)
	var wild: TPokemon = wild_from(species, int(TScriptCommands.arg(a, 1, "5")))
	if wild != null and TScriptCommands.arg(a, 2).to_lower() == GMAX_ARG:
		wild.gigantamax = true
	return _play_wild(ctx, "raidbattle", wild, species, {"raid": true})


## The wild Pokémon `id` names: the project's `WILD_DIR/<id>.json` when there is one, else the species
## `id` at `level`. Null for an unknown species.
static func wild_from(id: String, level: int) -> TPokemon:
	var file: String = WILD_DIR.path_join(id + ".json")
	if not id.is_empty() and FileAccess.file_exists(file):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
		if parsed is Dictionary:
			return TBw2Trainers.pokemon_from(parsed as Dictionary, "wild:" + id)
	return TPokemon.create(id, level)


## Starts a scripted wild battle (`wildbattle`, `raidbattle`): the message box closes first, as
## before a trainer's battle (`TBw2Trainers._start`), so the transition does not run under it.
static func _play_wild(ctx: TScriptContext, command: String, wild: TPokemon, species: String, extra: Dictionary) -> Variant:
	var player: TesseraPlayer = ctx.player()
	if wild == null or player == null or ctx.map == null or TParty.current().first_able() < 0:
		ctx.fail("%s: no such Pokémon '%s' or no party" % [command, species])
		TScript.set_var(TScript.RESULT, 0)
		return null
	TBw2WildBattle.last_outcome = &""
	if TMessage.is_open():
		TMessage.close()
	var battle_context: Dictionary = {"terrain": TBw2WildBattle.TERRAIN_GRASS, "environment": &"ground"}
	battle_context.merge(extra, true)
	TBw2Encounters.play(ctx.map, player, [wild] as Array[TPokemon], battle_context, TBw2EncounterTransition.Effect.CAVE)
	var target: TesseraActor = ctx.target
	return func() -> bool:
		if TBw2Encounters.is_busy():
			return false
		var beaten: bool = TBw2WildBattle.last_outcome == TBw2WildEngine.OUTCOME_WON or TBw2WildBattle.last_outcome == TBw2WildEngine.OUTCOME_CAUGHT
		TScript.set_var(TScript.RESULT, 1 if beaten else 0)
		if beaten and target != null and ctx.runner != null:
			ctx.runner.remove_object(target, true)
		return true


## Gives the tree's berries once a day (the day is kept in the save under the tree's key); else says
## none are left.
static func berry_tree(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var id: StringName = TItemScript.item_of(ctx, TScriptCommands.arg(a, 0))
	var quantity: int = TItemScript.quantity_of(a)
	var key: String = BERRY_TEXT_PREFIX + TScriptCommands.arg(a, 2)
	var today: String = str(int(Time.get_unix_time_from_system()) / SECONDS_PER_DAY)
	if TScript.get_text(key) == today:
		if TScriptCommands.show_message(ctx, str(TranslationServer.translate(KEY_BERRY_EMPTY)), false) == null:
			return null
		return TScriptCommands.wait_closed()
	var added: bool = id != &"" and TBag.current().add(id, quantity)
	if added:
		TScript.set_text(key, today)
	var many: bool = quantity > 1
	var message_key: StringName = TItemScript.KEY_FOUND_MANY if many else TItemScript.KEY_FOUND
	if not added:
		message_key = TItemScript.KEY_FOUND_MANY_NO_ROOM if many else TItemScript.KEY_FOUND_NO_ROOM
	var text: String = str(TranslationServer.translate(message_key)).format({"count": quantity, "item": TItemScript.item_text(id, TScriptCommands.arg(a, 0), quantity)})
	if TScriptCommands.show_message(ctx, text, false) == null:
		return null
	return TItemScript.hold_up(ctx, id if added else &"", 0)
