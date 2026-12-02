class_name TPokeApi
extends RefCounted
## A species' data from PokéAPI (https://pokeapi.co), the newest the games have, in the form the
## Creatures module writes (`TSpeciesFiles`, `TSpeciesOverrides`): types, base stats, abilities,
## catch rate, base experience, EVs, growth, gender, egg groups, height, weight, colour, learnset and
## evolution. Three requests a species (`pokemon-species`, its default `pokemon`, its
## `evolution-chain`), each kept in `cache_dir` so a species is asked for once.
##
## The learnset is the one of the newest main game the species is in (`LEARNSET_GAMES`: Scarlet and
## Violet with their DLC, else Sword and Shield, and so on back); the side games with movesets of
## their own (Legends: Arceus and Z-A, Champions, Let's Go, Colosseum, XD) are not used. A level 0
## move (learnt on evolving) stays at level 0, as Showdown's data has it. PokéAPI's names that
## Showdown writes otherwise are in `MOVE_ALIASES`. Moves Tessera's Dex does not have are left out
## and listed in `skipped_moves`. The evolution is the method PokéAPI marks as the
## current one (`is_default`), else the newest listed.

const BASE_URL: String = "https://pokeapi.co/api/v2/"
const CACHE_DIR: String = "user://pokeapi_cache"
const TIMEOUT: float = 20.0
## How many requests `prefetch` has open at once.
const PARALLEL: int = 6
## Newest first: each entry is one game with its DLC.
const LEARNSET_GAMES: Array[Array] = [["scarlet-violet", "the-teal-mask", "the-indigo-disk"],
	["sword-shield", "the-isle-of-armor", "the-crown-tundra"], ["brilliant-diamond-shining-pearl"], ["ultra-sun-ultra-moon"],
	["sun-moon"], ["omega-ruby-alpha-sapphire"], ["x-y"], ["black-2-white-2"], ["black-white"], ["heartgold-soulsilver"],
	["platinum"], ["diamond-pearl"], ["emerald"], ["firered-leafgreen"], ["ruby-sapphire"], ["crystal"], ["gold-silver"],
	["yellow"], ["red-blue"]]
const STAT_IDS: Dictionary[String, String] = {"hp": "hp", "attack": "atk", "defense": "def", "special-attack": "spa",
	"special-defense": "spd", "speed": "spe"}
const GROWTH: Dictionary[String, String] = {"medium": "medium", "medium-fast": "medium", "fast": "fast", "slow": "slow",
	"medium-slow": "parabolic", "slow-then-very-fast": "erratic", "fast-then-very-slow": "fluctuating"}
const EGG_GROUPS: Dictionary[String, String] = {"monster": "Monster", "water1": "Water 1", "bug": "Bug", "flying": "Flying",
	"ground": "Field", "fairy": "Fairy", "plant": "Grass", "humanshape": "Human-Like", "water3": "Water 3", "mineral": "Mineral",
	"indeterminate": "Amorphous", "water2": "Water 2", "ditto": "Ditto", "dragon": "Dragon", "no-eggs": "Undiscovered"}
const LEARN_METHODS: Dictionary[String, String] = {"level-up": "levelup", "machine": "tm", "egg": "egg", "tutor": "tutor"}
const TIMES: Dictionary[String, String] = {"day": "during the day", "night": "at night"}
## PokéAPI's move ids (as `BattleUtils.to_id` makes them) that Showdown spells otherwise.
const MOVE_ALIASES: Dictionary[String, String] = {"vicegrip": "visegrip"}

## Where answers are kept (`CACHE_DIR`; the tests point it at saved answers).
static var cache_dir: String = CACHE_DIR
## Whether only kept answers are used (the tests: a missing one fails instead of being asked for).
static var offline: bool = false

## Why the last request failed (a text key), "" when it did not.
var error: String = ""
var _host: Node = null


func _init(host: Node) -> void:
	_host = host


## The answer of `path`: the kept one, else from the network (null and `error` set when it cannot be
## had).
func get_json(path: String) -> Variant:
	var kept: Variant = from_cache(path)
	if kept != null:
		return kept
	return await _download(path)


## Asks for every path of `paths` not kept yet, `PARALLEL` at a time, and keeps the answers; returns
## when all have come (or failed: a failed one is asked for again when read).
func prefetch(paths: PackedStringArray) -> void:
	if offline or _host == null or not _host.is_inside_tree():
		return
	var wanted: PackedStringArray = PackedStringArray()
	for path: String in paths:
		if not path.is_empty() and not wanted.has(path) and from_cache(path) == null:
			wanted.append(path)
	var pending: Array[int] = [0]
	var next: Array[int] = [0]
	var start_one: Callable = func(start: Callable) -> void:
		if next[0] >= wanted.size():
			return
		var path: String = wanted[next[0]]
		next[0] += 1
		var request: HTTPRequest = HTTPRequest.new()
		request.timeout = TIMEOUT
		_host.add_child(request)
		pending[0] += 1
		request.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
			if result == HTTPRequest.RESULT_SUCCESS and code == 200:
				var text: String = body.get_string_from_utf8()
				if JSON.parse_string(text) is Dictionary:
					DirAccess.make_dir_recursive_absolute(cache_dir)
					var out: FileAccess = FileAccess.open(_cache_file(path), FileAccess.WRITE)
					if out != null:
						out.store_string(text)
						out.close()
			request.queue_free()
			pending[0] -= 1
			start.call(start))
		if request.request(_url(path)) != OK:
			request.queue_free()
			pending[0] -= 1
			start.call(start)
	for i: int in mini(PARALLEL, wanted.size()):
		start_one.call(start_one)
	while pending[0] > 0:
		await _host.get_tree().process_frame


## The kept answer of `path`, or null.
static func from_cache(path: String) -> Variant:
	var file: String = _cache_file(path)
	if not FileAccess.file_exists(file):
		return null
	var cached: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	return cached if cached is Dictionary else null


static func _url(path: String) -> String:
	return path if path.begins_with("http") else BASE_URL + path


static func _cache_file(path: String) -> String:
	return cache_dir.path_join(_url(path).trim_prefix(BASE_URL).trim_suffix("/").replace("/", "_") + ".json")


## The answer of `path` (under `BASE_URL`, or a full PokéAPI url) from the network, kept in the cache;
## null (and `error` set) when it cannot be had. `bundle` reads `from_cache` first and asks the
## network only for what is not kept.
func _download(path: String) -> Variant:
	var url: String = _url(path)
	var cache_file: String = _cache_file(path)
	if offline:
		error = "APP_POKEAPI_ERROR_NETWORK"
		return null
	if _host == null or not _host.is_inside_tree():
		error = "APP_POKEAPI_ERROR_NETWORK"
		return null
	var request: HTTPRequest = HTTPRequest.new()
	request.timeout = TIMEOUT
	_host.add_child(request)
	if request.request(url) != OK:
		request.queue_free()
		error = "APP_POKEAPI_ERROR_NETWORK"
		return null
	var answer: Array = await request.request_completed
	request.queue_free()
	var code: int = int(answer[1])
	if int(answer[0]) != HTTPRequest.RESULT_SUCCESS:
		error = "APP_POKEAPI_ERROR_NETWORK"
		return null
	if code == 404:
		error = "APP_POKEAPI_ERROR_NOT_FOUND"
		return null
	if code != 200:
		error = "APP_POKEAPI_ERROR_NETWORK"
		return null
	var text: String = (answer[3] as PackedByteArray).get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		error = "APP_POKEAPI_ERROR_NETWORK"
		return null
	DirAccess.make_dir_recursive_absolute(cache_dir)
	var out: FileAccess = FileAccess.open(cache_file, FileAccess.WRITE)
	if out != null:
		out.store_string(text)
		out.close()
	return parsed


## A species' three answers ({species, pokemon, chain}) by name or National Dex number; empty (and
## `error` set) when PokéAPI has no such species or cannot be reached.
func bundle(name_or_number: String) -> Dictionary:
	error = ""
	var key: String = slug(name_or_number)
	if key.is_empty():
		error = "APP_POKEAPI_ERROR_NOT_FOUND"
		return {}
	var species: Variant = from_cache("pokemon-species/" + key)
	if species == null:
		species = await _download("pokemon-species/" + key)
	if species == null:
		return {}
	var pokemon_url: String = ""
	for variety: Variant in (species as Dictionary).get("varieties", []):
		if bool((variety as Dictionary).get("is_default", false)):
			pokemon_url = str(((variety as Dictionary)["pokemon"] as Dictionary)["url"])
	var pokemon_path: String = pokemon_url if not pokemon_url.is_empty() else "pokemon/" + key
	var pokemon: Variant = from_cache(pokemon_path)
	if pokemon == null:
		pokemon = await _download(pokemon_path)
	if pokemon == null:
		return {}
	var chain: Variant = null
	var chain_link: Variant = (species as Dictionary).get("evolution_chain")
	if chain_link is Dictionary:
		var chain_path: String = str((chain_link as Dictionary)["url"])
		chain = from_cache(chain_path)
		if chain == null:
			chain = await _download(chain_path)
	return {"species": species, "pokemon": pokemon, "chain": chain if chain is Dictionary else {}}


## Like `bundle`, for a species or one of its forms (`form_name`, e.g. "Zoroark-Hisui", of the species
## `base_name`): the species' answer and chain, and the variety of PokéAPI named as the form
## ("zoroark-hisui"); the species' default variety for the species itself, or when PokéAPI names the
## form otherwise (then `variety_found` is false).
func form_bundle(form_name: String, base_name: String) -> Dictionary:
	var answers: Dictionary = await bundle(base_name)
	if answers.is_empty() or form_name == base_name:
		if not answers.is_empty():
			answers["variety_found"] = true
		return answers
	var wanted: String = slug(form_name)
	for variety: Variant in (answers["species"] as Dictionary).get("varieties", []):
		var link: Dictionary = (variety as Dictionary).get("pokemon", {}) as Dictionary
		if str(link.get("name", "")) == wanted:
			var pokemon: Variant = await get_json(str(link.get("url", "")))
			if pokemon is Dictionary:
				answers["pokemon"] = pokemon
				answers["variety_found"] = true
				return answers
	answers["variety_found"] = false
	return answers


## A Pokédex entry from a species' answer, for the game's `languages` (codes): {category: {code:
## genus}, text: {code: flavor text}, color, shape}. Each language takes the newest game's text
## PokéAPI has in it (its entries are oldest first); a language PokéAPI lacks is left out.
static func dex_of(species: Dictionary, languages: PackedStringArray) -> Dictionary:
	var category: Dictionary = {}
	var text: Dictionary = {}
	for code: String in languages:
		var api_code: String = api_language(code)
		for genus: Variant in species.get("genera", []):
			if str(((genus as Dictionary).get("language", {}) as Dictionary).get("name", "")) == api_code:
				category[code] = str((genus as Dictionary).get("genus", ""))
		for entry: Variant in species.get("flavor_text_entries", []):
			if str(((entry as Dictionary).get("language", {}) as Dictionary).get("name", "")) == api_code:
				text[code] = clean_text(str((entry as Dictionary).get("flavor_text", "")))
	var out: Dictionary = {"category": category, "text": text}
	var color: String = str((species.get("color", {}) as Dictionary).get("name", "")).capitalize()
	if not color.is_empty():
		out["color"] = color
	var shape_url: String = str((species.get("shape", {}) as Dictionary).get("url", "")) if species.get("shape") is Dictionary else ""
	var shape_number: int = shape_url.trim_suffix("/").get_file().to_int()
	if shape_number >= 1 and shape_number <= TSpeciesArt.SHAPES.size():
		out["shape"] = TSpeciesArt.SHAPES[shape_number - 1]
	return out


## PokéAPI's language name of a game language code ("zh_CN" → "zh-hans").
static func api_language(code: String) -> String:
	return str({"zh_CN": "zh-hans", "zh_TW": "zh-hant", "zh": "zh-hans", "ja": "ja", "pt_BR": "pt-br"}.get(code, code.to_lower().replace("_", "-")))


## A flavor text as the games print it on one paragraph (PokéAPI keeps the cartridge's line and page
## breaks and soft hyphens).
static func clean_text(value: String) -> String:
	var out: String = value.replace("\u00ad\n", "").replace("\u00ad", "").replace("-\n", "-").replace("\n", " ").replace("\f", " ")
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.strip_edges()


## PokéAPI's name of a species from Tessera's ("Mr. Mime" → "mr-mime", "Nidoran-F" → "nidoran-f"),
## or the number as given.
static func slug(species_name: String) -> String:
	var text: String = species_name.strip_edges().to_lower()
	if text.is_valid_int():
		return str(text.to_int())
	text = text.replace("♀", "-f").replace("♂", "-m").replace("é", "e").replace(". ", "-").replace(" ", "-")
	var out: String = ""
	for character: String in text:
		if (character >= "a" and character <= "z") or (character >= "0" and character <= "9") or character == "-":
			out += character
	return out


## The species' data in the files' form from its `bundle`: {name, num, fields, skipped_moves}.
## `name_of` turns a PokéAPI species name into Tessera's (for its evolutions).
static func to_fields(answers: Dictionary, name_of: Callable) -> Dictionary:
	var species: Dictionary = answers.get("species", {}) as Dictionary
	var pokemon: Dictionary = answers.get("pokemon", {}) as Dictionary
	var fields: Dictionary = {}
	var types: Array = []
	var slots: Array = (pokemon.get("types", []) as Array).duplicate()
	slots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["slot"]) < int(b["slot"]))
	for slot: Variant in slots:
		types.append(str(((slot as Dictionary)["type"] as Dictionary)["name"]).capitalize())
	fields["types"] = types
	var stats: Dictionary = {}
	var evs: Dictionary = {}
	for entry: Variant in pokemon.get("stats", []):
		var stat: String = STAT_IDS.get(str(((entry as Dictionary)["stat"] as Dictionary)["name"]), "")
		if not stat.is_empty():
			stats[stat] = int((entry as Dictionary)["base_stat"])
			evs[stat] = int((entry as Dictionary)["effort"])
	fields["base_stats"] = stats
	fields["ev_yield"] = evs
	var abilities: Dictionary = {}
	for entry: Variant in pokemon.get("abilities", []):
		var ability: Dictionary = entry as Dictionary
		var slot_key: String = "H" if bool(ability.get("is_hidden", false)) else str(int(ability.get("slot", 1)) - 1)
		abilities[slot_key] = BattleUtils.to_id(str((ability["ability"] as Dictionary)["name"]))
	fields["abilities"] = abilities
	fields["height_m"] = snappedf(float(pokemon.get("height", 0)) / 10.0, 0.1)
	fields["weight_kg"] = snappedf(float(pokemon.get("weight", 0)) / 10.0, 0.1)
	if pokemon.get("base_experience") != null:
		fields["base_exp"] = int(pokemon["base_experience"])
	fields["catch_rate"] = int(species.get("capture_rate", TBw2SpeciesData.DEFAULT_CATCH_RATE))
	fields["growth"] = GROWTH.get(str((species.get("growth_rate", {}) as Dictionary).get("name", "")), "medium")
	fields["color"] = str((species.get("color", {}) as Dictionary).get("name", "")).capitalize()
	var gender_rate: int = int(species.get("gender_rate", 4))
	match gender_rate:
		-1:
			fields["gender"] = "N"
			fields["gender_ratio"] = {}
		0:
			fields["gender"] = "M"
			fields["gender_ratio"] = {}
		8:
			fields["gender"] = "F"
			fields["gender_ratio"] = {}
		_:
			fields["gender"] = ""
			fields["gender_ratio"] = {"M": snappedf(1.0 - gender_rate / 8.0, 0.0001), "F": snappedf(gender_rate / 8.0, 0.0001)}
	var groups: Array = []
	for group: Variant in species.get("egg_groups", []):
		groups.append(EGG_GROUPS.get(str((group as Dictionary)["name"]), str((group as Dictionary)["name"]).capitalize()))
	fields["egg_groups"] = groups
	var skipped: PackedStringArray = PackedStringArray()
	fields["learnset"] = learnset_of(pokemon, skipped)
	fields.merge(evolution_of(str(species.get("name", "")), answers.get("chain", {}) as Dictionary, name_of), true)
	return {"name": english_name(species), "num": int(species.get("id", 0)), "fields": fields, "skipped_moves": skipped,
		"learnset_game": learnset_game(pokemon)}


## Showdown's id of a PokéAPI move name ("vice-grip" → "visegrip").
static func move_id(api_name: String) -> String:
	var id: String = BattleUtils.to_id(api_name)
	return MOVE_ALIASES.get(id, id)


static func english_name(species: Dictionary) -> String:
	for entry: Variant in species.get("names", []):
		if str(((entry as Dictionary)["language"] as Dictionary)["name"]) == "en":
			return str((entry as Dictionary)["name"])
	return str(species.get("name", "")).capitalize()


## The newest main game (`LEARNSET_GAMES`) the species learns moves by level in, as its first
## version group's name ("" when none).
static func learnset_game(pokemon: Dictionary) -> String:
	var present: Dictionary[String, bool] = {}
	for move: Variant in pokemon.get("moves", []):
		for detail: Variant in (move as Dictionary).get("version_group_details", []):
			if str(((detail as Dictionary)["move_learn_method"] as Dictionary)["name"]) == "level-up":
				present[str(((detail as Dictionary)["version_group"] as Dictionary)["name"])] = true
	for game: Array in LEARNSET_GAMES:
		for group: Variant in game:
			if present.has(str(group)):
				return str(game[0])
	return ""


## The learnset of the newest main game the species is in, in the files' form; the moves Tessera's
## Dex lacks are appended to `skipped`.
static func learnset_of(pokemon: Dictionary, skipped: PackedStringArray) -> Dictionary:
	var lists: Dictionary = {"levelup": [], "tm": [], "egg": [], "tutor": []}
	var first: String = learnset_game(pokemon)
	var game: Array = []
	for each: Array in LEARNSET_GAMES:
		if str(each[0]) == first:
			game = each
	var levels: Dictionary[String, int] = {}
	for move: Variant in pokemon.get("moves", []):
		var id: String = move_id(str(((move as Dictionary)["move"] as Dictionary)["name"]))
		for detail: Variant in (move as Dictionary).get("version_group_details", []):
			var info: Dictionary = detail as Dictionary
			if not game.has(str((info["version_group"] as Dictionary)["name"])):
				continue
			var kind: String = LEARN_METHODS.get(str((info["move_learn_method"] as Dictionary)["name"]), "")
			if kind.is_empty():
				continue
			if BattleDex.get_move(id) == null:
				if not skipped.has(id):
					skipped.append(id)
				continue
			if kind == "levelup":
				var level: int = maxi(0, int(info.get("level_learned_at", 1)))
				var key: String = "%d|%s" % [level, id]
				if not levels.has(key):
					levels[key] = level
					(lists["levelup"] as Array).append([level, id])
			elif not (lists[kind] as Array).has(id):
				(lists[kind] as Array).append(id)
	(lists["levelup"] as Array).sort_custom(func(a: Array, b: Array) -> bool:
		return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and str(a[1]) < str(b[1])))
	for kind: String in ["tm", "egg", "tutor"]:
		(lists[kind] as Array).sort()
	return lists


## How the species evolves (from its node of the chain) and what into, in the Dex's fields, with
## `evo_item_options`: every item any of its ways uses (a form's own, as Sinistcha's two teacups).
static func evolution_of(species_slug: String, chain: Dictionary, name_of: Callable) -> Dictionary:
	var out: Dictionary = {"prevo": "", "evos": [], "evo_type": "", "evo_level": 0, "evo_item": "", "evo_move": "", "evo_condition": ""}
	var found: Array = _find(chain.get("chain", {}) as Dictionary, species_slug, null)
	if found.is_empty():
		return out
	var node: Dictionary = found[0] as Dictionary
	var parent: Variant = found[1]
	var evos: Array = []
	for child: Variant in node.get("evolves_to", []):
		evos.append(name_of.call(str(((child as Dictionary)["species"] as Dictionary)["name"])))
	out["evos"] = evos
	if parent == null:
		return out
	out["prevo"] = name_of.call(str(((parent as Dictionary)["species"] as Dictionary)["name"]))
	var details: Array = node.get("evolution_details", []) as Array
	if details.is_empty():
		return out
	var chosen: Dictionary = details[details.size() - 1] as Dictionary
	var items: Array = []
	for detail: Variant in details:
		if bool((detail as Dictionary).get("is_default", false)):
			chosen = detail as Dictionary
		for key: String in ["item", "held_item"]:
			var item: String = BattleUtils.to_id(_name((detail as Dictionary).get(key)))
			if not item.is_empty() and not items.has(item):
				items.append(item)
	out.merge(method_of(chosen), true)
	out["evo_item_options"] = items
	return out


## One evolution's way in the Dex's fields (`TBw2Evolution`): by level, friendship, held item,
## known move, item or trade; what the game does not check is kept as the condition's text.
static func method_of(detail: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var trigger: String = str(_name(detail.get("trigger")))
	var extra: PackedStringArray = PackedStringArray()
	var time: String = str(detail.get("time_of_day", ""))
	if TIMES.has(time):
		extra.append(TIMES[time])
	match trigger:
		"level-up", "in-battle-level-up":
			if detail.get("held_item") != null:
				out["evo_type"] = TBw2Evolution.TYPE_HOLD
				out["evo_item"] = BattleUtils.to_id(_name(detail["held_item"]))
			elif detail.get("known_move") != null:
				out["evo_type"] = TBw2Evolution.TYPE_MOVE
				out["evo_move"] = move_id(_name(detail["known_move"]))
			elif detail.get("min_happiness") != null:
				out["evo_type"] = TBw2Evolution.TYPE_FRIENDSHIP
			elif detail.get("min_level") != null:
				out["evo_type"] = ""
				out["evo_level"] = int(detail["min_level"])
			else:
				out["evo_type"] = "other"
		"use-item":
			out["evo_type"] = TBw2Evolution.TYPE_ITEM
			out["evo_item"] = BattleUtils.to_id(_name(detail.get("item")))
		"trade":
			out["evo_type"] = "trade"
			if detail.get("held_item") != null:
				out["evo_item"] = BattleUtils.to_id(_name(detail["held_item"]))
		_:
			out["evo_type"] = "other"
			extra.append(trigger.replace("-", " "))
	if detail.get("known_move_type") != null:
		extra.append("with a %s-type move" % _name(detail["known_move_type"]).capitalize())
	if detail.get("min_affection") != null:
		extra.append("with high affection")
	if detail.get("location") != null:
		extra.append("at " + _name(detail["location"]).replace("-", " "))
	if detail.get("party_species") != null:
		extra.append("with %s in party" % _name(detail["party_species"]).capitalize())
	if detail.get("gender") != null:
		extra.append("female" if int(detail["gender"]) == 1 else "male")
	if bool(detail.get("needs_overworld_rain", false)):
		extra.append("during rain")
	if detail.get("min_steps") != null:
		extra.append("walk %d steps in Let's Go" % int(detail["min_steps"]))
	if detail.get("used_move") != null:
		extra.append("use %s %d times" % [_name(detail["used_move"]).replace("-", " ").capitalize(), int(detail.get("min_move_count", 1))])
	if detail.get("min_damage_taken") != null:
		extra.append("receive %d+ damage without fainting" % int(detail["min_damage_taken"]))
	if detail.get("relative_physical_stats") != null:
		extra.append(["with an Atk stat < its Def stat", "with equal Atk and Def stats", "with an Atk stat > its Def stat"][clampi(int(detail["relative_physical_stats"]) + 1, 0, 2)])
	if bool(detail.get("turn_upside_down", false)):
		extra.append("with the console turned upside-down")
	if detail.get("trade_species") != null:
		extra.append("with a " + _name(detail["trade_species"]).capitalize())
	if detail.get("party_type") != null:
		extra.append("with a %s-type in party" % _name(detail["party_type"]).capitalize())
	if detail.get("min_beauty") != null:
		extra.append("with high beauty")
	if detail.get("min_level") != null and out.get("evo_type") != "":
		out["evo_level"] = int(detail["min_level"])
	out["evo_condition"] = ", ".join(extra)
	return out


static func _find(node: Dictionary, species_slug: String, parent: Variant) -> Array:
	if node.is_empty():
		return []
	if str((node.get("species", {}) as Dictionary).get("name", "")) == species_slug:
		return [node, parent]
	for child: Variant in node.get("evolves_to", []):
		var found: Array = _find(child as Dictionary, species_slug, node)
		if not found.is_empty():
			return found
	return []


static func _name(link: Variant) -> String:
	return str((link as Dictionary).get("name", "")) if link is Dictionary else ""
