class_name TTrainerFiles
extends RefCounted
## The trainers of a project as the editor's Trainers module edits them: one JSON file each in the
## project's `data/trainers/` (`TBw2Trainers.DIR`, which the game reads), named by the trainer's id.
## A trainer: `name`, `class` (a `TBw2TrainerClasses` id), `double`, `money`, `intro`, `defeat` and
## `party`, up to six Pokémon (`{species, level, item, ability, gender, difficulty, moves}`;
## "Species level" entries of older files read as such), and `messages`: for each of
## `MESSAGE_EVENTS` the key of its line in the game's texts (`TGameTexts`, every language of the
## game), named `TRAINER_<ID>_<EVENT>`.

const MAX_PARTY: int = 6
## The moments a trainer speaks, as B2W2's trainer messages (`res/trainers/data` `messages`):
## before the battle (TRMSG_START), on its first damage taken that does not faint
## (TRMSG_FIGHT_FIRST_DAMAGE), on sending its last Pokémon (TRMSG_FIGHT_POKE_LAST), when its last
## Pokémon falls under half its HP (TRMSG_FIGHT_POKE_LAST_HP_HALF) and on losing (TRMSG_LOSE).
const MESSAGE_EVENTS: PackedStringArray = ["BEFORE_BATTLE", "FIRST_DAMAGE", "LAST_POKEMON_SENT", "LAST_POKEMON_LOW_HP", "ON_DEFEAT"]


static func folder(project_dir: String) -> String:
	return TGodotText.project_file(project_dir, TBw2Trainers.DIR)


static func file(project_dir: String, id: String) -> String:
	return folder(project_dir).path_join(id + ".json")


## The project's trainer ids, sorted.
static func ids(project_dir: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for name: String in DirAccess.get_files_at(folder(project_dir)):
		if name.get_extension() == "json":
			out.append(name.get_basename())
	out.sort()
	return out


## A trainer as written, its party's entries as Pokémon fields; empty when there is none.
static func read(project_dir: String, id: String) -> Dictionary:
	var path: String = file(project_dir, id)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return {}
	var data: Dictionary = parsed as Dictionary
	var party: Array = []
	for entry: Variant in data.get("party", []) as Array:
		party.append(pokemon_fields(entry))
	data["party"] = party
	if data.has("money"):
		data["money"] = int(data["money"])
	return data


## A party entry as Pokémon fields ("Species level" becomes `{species, level}`; numbers as ints, JSON
## reading them as floats).
static func pokemon_fields(entry: Variant) -> Dictionary:
	if entry is Dictionary:
		var fields: Dictionary = (entry as Dictionary).duplicate(true)
		for key: String in ["level", "difficulty"]:
			if fields.has(key):
				fields[key] = int(fields[key])
		return fields
	var parts: PackedStringArray = str(entry).strip_edges().rsplit(" ", true, 1)
	var level: int = parts[1].to_int() if parts.size() > 1 and parts[1].is_valid_int() else 5
	return {"species": parts[0], "level": level}


static func write(project_dir: String, id: String, data: Dictionary) -> Error:
	DirAccess.make_dir_recursive_absolute(folder(project_dir))
	var out: FileAccess = FileAccess.open(file(project_dir, id), FileAccess.WRITE)
	if out == null:
		return FileAccess.get_open_error()
	out.store_string(JSON.stringify(data, "\t", false))
	out.close()
	return OK


## A free id from a name ("Youngster Joey": "youngster_joey", then "youngster_joey_2"…).
static func free_id(project_dir: String, from_name: String) -> String:
	var base: String = from_name.to_snake_case().validate_filename().replace(" ", "_")
	if base.is_empty():
		base = "trainer"
	var id: String = base
	var n: int = 2
	while FileAccess.file_exists(file(project_dir, id)):
		id = "%s_%d" % [base, n]
		n += 1
	return id


## Makes a trainer named `trainer_name` of class `class_id` with no Pokémon; returns its id.
static func create(project_dir: String, trainer_name: String, class_id: String = "youngster") -> String:
	var id: String = free_id(project_dir, trainer_name)
	var money: int = int(TBw2TrainerClasses.data(class_id).get("money", TBw2WildBattle.DEFAULT_MONEY_BASE))
	write(project_dir, id, {"name": trainer_name, "class": class_id, "double": false, "money": money, "intro": "", "defeat": "", "party": []})
	return id


## Copies a trainer under a new id ("<name> copy"); returns it, "" when there is nothing to copy.
static func copy_of(project_dir: String, id: String) -> String:
	var data: Dictionary = read(project_dir, id)
	if data.is_empty():
		return ""
	var copy_id: String = free_id(project_dir, id + "_copy")
	var messages: Dictionary = {}
	for event: Variant in data.get("messages", {}) as Dictionary:
		var key: String = message_key(copy_id, str(event))
		TGameTexts.set_texts(project_dir, key, TGameTexts.texts(project_dir, str((data["messages"] as Dictionary)[event])))
		messages[str(event)] = key
	data["messages"] = messages
	write(project_dir, copy_id, data)
	return copy_id


## Removes a trainer and its lines from the game's texts.
static func remove(project_dir: String, id: String) -> Error:
	var keys: PackedStringArray = PackedStringArray()
	for key: Variant in (read(project_dir, id).get("messages", {}) as Dictionary).values():
		keys.append(str(key))
	if not keys.is_empty():
		TGameTexts.remove(project_dir, keys)
	return DirAccess.remove_absolute(file(project_dir, id))


## The key of a trainer's line for an event: `TRAINER_<ID>_<EVENT>`.
static func message_key(id: String, event: String) -> String:
	return "TRAINER_%s_%s" % [id.to_upper(), event]


## The lines a trainer needs before a map character can battle with it (`problems`).
const NEEDED_MESSAGES: PackedStringArray = ["BEFORE_BATTLE", "ON_DEFEAT"]


## What a trainer lacks to be chosen for a map character: "species" (no Pokémon with a species in its
## team), "BEFORE_BATTLE" or "ON_DEFEAT" (no text of that line in the game's main language, the first,
## which the other languages fall back to). Empty when it is ready.
static func problems(project_dir: String, id: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var data: Dictionary = read(project_dir, id)
	var has_species: bool = false
	for entry: Variant in data.get("party", []):
		if entry is Dictionary and not str((entry as Dictionary).get("species", "")).strip_edges().is_empty():
			has_species = true
	if not has_species:
		out.append("species")
	var main: String = TGameTexts.languages(project_dir)[0]
	for event: String in NEEDED_MESSAGES:
		if str(message_texts(project_dir, data, event).get(main, "")).strip_edges().is_empty():
			out.append(event)
	return out


## Whether a trainer can be chosen for a map character (`problems` empty).
static func is_ready(project_dir: String, id: String) -> bool:
	return problems(project_dir, id).is_empty()


## What a trainer lacks, in words ("a Pokémon with a species, the line Before the battle").
static func problems_text(project_dir: String, id: String) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for problem: String in problems(project_dir, id):
		parts.append(TranslationServer.translate("APP_TRAINERS_NEEDS_SPECIES" if problem == "species" else "APP_TRAINERS_EVENT_" + problem))
	return ", ".join(parts)


## A trainer's line for an event in each language (older files: `intro` and `defeat` as the
## first language's text of BEFORE_BATTLE and ON_DEFEAT).
static func message_texts(project_dir: String, data: Dictionary, event: String) -> Dictionary[String, String]:
	var key: String = str((data.get("messages", {}) as Dictionary).get(event, ""))
	if not key.is_empty():
		return TGameTexts.texts(project_dir, key)
	var old: String = str(data.get("intro" if event == "BEFORE_BATTLE" else ("defeat" if event == "ON_DEFEAT" else ""), ""))
	var out: Dictionary[String, String] = {}
	if not old.is_empty():
		out[TGameTexts.languages(project_dir)[0]] = old
	return out
