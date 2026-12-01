class_name TSpeciesBuilder
extends RefCounted
## A species and its forms in Pokémon Showdown's form, from PokéAPI with the Showdown layer laid over
## (`TShowdownLayer`; docs/dev/pokebw2/SPECIES_LAYER.md), ready for `BattleDexSchema.to_resource`.
##
## From PokéAPI: every variety (`pokemon-species.varieties`, `/pokemon/<variety>`) with its stats,
## types, abilities, size and learnset (`TPokeApi.learnset_of`, newest main game), and the forms of
## its default variety; what brings a form on comes from `/pokemon-form/<form>` (`trigger_conditions`,
## `is_battle_only`, `is_mega`), written as Showdown does:
## - a Mega or Primal (held item, Mega or battle only): `requiredItem`;
## - Gigantamax: `changesFrom`, and as Showdown a placeholder (`placeholderFor`, weight 0; PokéAPI
##   gives 1000 kg);
## - by an ability or a move, battle only: `requiredAbility` / `requiredMove` and `battleOnly`;
## - by a held item, battle only (Zacian, Zamazenta): `requiredItem` and `battleOnly`; not battle
##   only (Giratina, Arceus' plates): `requiredItem(s)` and `changesFrom`;
## - a form of a species whose forms switch outside battle (Rotom): `changesFrom`;
## - a form of the default variety with no variety of its own and nothing that brings it on: a
##   cosmetic form (`isCosmeticForme`), listed in the base's `cosmeticFormes`.
## The base gets `otherFormes` (every form but Gigantamax and cosmetic ones), `formeOrder` and
## `baseForme`; a species of 1 base HP gets `maxHP` 1 (Shedinja); the tags PokéAPI gives (Mythical,
## Sub-Legendary for a legendary, Paradox from its genus). Then `TShowdownLayer.apply` lays the
## layer's overrides over each entry (and its `learnsetExtra`, Showdown's moves of the same
## generation PokéAPI lacks, into the learnset; a `learnset` of `null` leaves a form learning its
## species' moves, as Showdown has it for a Mega or Gigantamax), the layer's own forms of the species
## are added whole, and a cosmetic form its base does not list is left out.

const STATS: Dictionary[String, String] = {"hp": "hp", "attack": "atk", "defense": "def", "special-attack": "spa",
	"special-defense": "spd", "speed": "spe"}
## Showdown's learnset sources by PokéAPI game: generation and letter by learn method.
const GENERATIONS: Dictionary[String, String] = {"scarlet-violet": "9", "sword-shield": "8", "brilliant-diamond-shining-pearl": "8",
	"ultra-sun-ultra-moon": "7", "sun-moon": "7", "omega-ruby-alpha-sapphire": "6", "x-y": "6", "black-2-white-2": "5",
	"black-white": "5", "heartgold-soulsilver": "4", "platinum": "4", "diamond-pearl": "4", "emerald": "3",
	"firered-leafgreen": "3", "ruby-sapphire": "3", "crystal": "2", "gold-silver": "2", "yellow": "1", "red-blue": "1"}
const LEARN_LETTERS: Dictionary[String, String] = {"levelup": "L", "tm": "M", "egg": "E", "tutor": "T"}
const PAUSE: float = 0.25

var api: TPokeApi = null
## Whether the Showdown layer is laid over (`extract_showdown_layer.gd` builds without it, to see
## where Showdown differs).
var use_layer: bool = true
## Moves PokéAPI teaches that Tessera's Dex does not have, by species (Showdown id).
var skipped_moves: Dictionary = {}
var _tree: SceneTree = null


func _init(host: Node) -> void:
	api = TPokeApi.new(host)
	_tree = host.get_tree() if host != null else null


## The entries of species `number` and its forms in Showdown's form, by Showdown id, each with its
## learnset as "learnset" ({move id: [sources]}); empty (and `api.error` set) when PokéAPI fails.
func build(number: int) -> Dictionary:
	var species: Dictionary = await _answer("pokemon-species/%d" % number) as Dictionary
	if species.is_empty():
		return {}
	var slug: String = str(species["name"])
	var shown: String = TShowdownLayer.species_name(slug, TPokeApi.english_name(species))
	await _prefetch_all(species)
	var names: Dictionary[String, String] = await _chain_names(species)
	var chain: Dictionary = {}
	if species.get("evolution_chain") is Dictionary:
		chain = await _answer(str((species["evolution_chain"] as Dictionary)["url"])) as Dictionary
	var entries: Dictionary = {}
	var base_raw: Dictionary = {}
	var default_pokemon: Dictionary = {}
	var other_formes: PackedStringArray = PackedStringArray()
	var cosmetic: PackedStringArray = PackedStringArray()
	var api_forms: Dictionary[String, String] = {}
	var form_name_of: Callable = func(api_name: String) -> String: return TShowdownLayer.showdown_name(api_name, slug, shown, false)
	for variety: Variant in species.get("varieties", []):
		var link: Dictionary = (variety as Dictionary)["pokemon"] as Dictionary
		var pokemon_name: String = str(link["name"])
		var is_default: bool = bool((variety as Dictionary).get("is_default", false))
		var form_shown: String = TShowdownLayer.showdown_name(pokemon_name, slug, shown, is_default)
		if form_shown.is_empty():
			continue
		var pokemon: Dictionary = await _answer(str(link["url"])) as Dictionary
		if pokemon.is_empty():
			return {}
		if is_default:
			default_pokemon = pokemon
		var raw: Dictionary = _pokemon_raw(pokemon, species, number, form_shown)
		var forms: Array = pokemon.get("forms", []) as Array
		api_forms[BattleUtils.to_id(form_shown)] = str((forms[0] as Dictionary)["name"]) if not forms.is_empty() else pokemon_name
		if form_shown == shown:
			base_raw = raw
		else:
			raw.erase("tags")
			raw["baseSpecies"] = shown
			raw["forme"] = form_shown.trim_prefix(shown + "-")
			var form: Dictionary = await _answer(str(((forms[0] as Dictionary)["url"]))) as Dictionary if not forms.is_empty() else {}
			_bring_on(raw, form, species, shown, form_name_of)
			if _trigger(form) != "gigantamax-factor":
				other_formes.append(form_shown)
		var learnset: Dictionary = learnset_of(pokemon, BattleUtils.to_id(form_shown))
		if not learnset.is_empty():
			raw["learnset"] = learnset
		entries[BattleUtils.to_id(form_shown)] = raw
	for form_link: Variant in default_pokemon.get("forms", []):
		var form_name: String = str((form_link as Dictionary)["name"])
		var form_shown: String = TShowdownLayer.showdown_name(form_name, slug, shown, false)
		var id: String = BattleUtils.to_id(form_shown)
		if form_name == str(default_pokemon.get("name", "")) or form_shown.is_empty() or entries.has(id) or id == BattleUtils.to_id(shown):
			continue
		var form: Dictionary = await _answer(str((form_link as Dictionary)["url"])) as Dictionary
		var raw: Dictionary = {"name": form_shown, "baseSpecies": shown, "forme": form_shown.trim_prefix(shown + "-")}
		if (form.get("trigger_conditions", []) as Array).is_empty():
			raw["isCosmeticForme"] = true
			cosmetic.append(form_shown)
		else:
			raw.merge(_pokemon_raw(default_pokemon, species, number, form_shown), false)
			raw.erase("tags")
			var types: Array = []
			for slot: Variant in form.get("types", []):
				types.append(str(((slot as Dictionary)["type"] as Dictionary)["name"]).capitalize())
			if not types.is_empty():
				raw["types"] = types
			_bring_on(raw, form, species, shown, form_name_of)
			other_formes.append(form_shown)
		entries[id] = raw
	if base_raw.is_empty():
		return {}
	var default_form: String = str(((default_pokemon.get("forms", [{}]) as Array)[0] as Dictionary).get("name", slug)) if not (default_pokemon.get("forms", []) as Array).is_empty() else slug
	for id: String in api_forms:
		var is_base: bool = entries.has(id) and str((entries[id] as Dictionary).get("name", "")) == shown
		(entries[id] as Dictionary).merge(evolution_of(slug, chain, names, api_forms[id], is_base, default_form), true)
	if str(default_pokemon.get("name", slug)) != slug and not TShowdownLayer.names().has(str(default_pokemon.get("name", ""))):
		base_raw["baseForme"] = TShowdownLayer.title(str(default_pokemon["name"]).trim_prefix(slug + "-"))
	if not other_formes.is_empty():
		base_raw["otherFormes"] = Array(other_formes)
	if not cosmetic.is_empty():
		base_raw["cosmeticFormes"] = Array(cosmetic)
	if not other_formes.is_empty() or not cosmetic.is_empty():
		base_raw["formeOrder"] = [shown] + Array(other_formes) + Array(cosmetic)
	if not use_layer:
		return entries
	for id: String in TShowdownLayer.own():
		var own: Dictionary = TShowdownLayer.own()[id] as Dictionary
		if str(own.get("baseSpecies", "")) == shown:
			entries[id] = own.duplicate(true)
	var out: Dictionary = {}
	for id: String in entries:
		var entry: Dictionary = TShowdownLayer.apply(id, entries[id] as Dictionary)
		var extra: Dictionary = entry.get("learnsetExtra", {}) as Dictionary
		entry.erase("learnsetExtra")
		if not extra.is_empty():
			var learnset: Dictionary = (entry.get("learnset", {}) as Dictionary).duplicate(true)
			for move: String in extra:
				var sources: Array = (learnset.get(move, []) as Array).duplicate()
				for source: Variant in extra[move]:
					if not sources.has(source):
						sources.append(source)
				learnset[move] = sources
			entry["learnset"] = learnset
		out[id] = entry
	var listed: Array = (out.get(BattleUtils.to_id(shown), {}) as Dictionary).get("cosmeticFormes", []) as Array
	for id: String in out.keys():
		var entry: Dictionary = out[id] as Dictionary
		if bool(entry.get("isCosmeticForme", false)) and not listed.has(entry.get("name")):
			out.erase(id)
	return out


## A variety's data in Showdown's form: name, number, types, stats, abilities, size, colour,
## gender, egg groups, tags and Shedinja's HP.
func _pokemon_raw(pokemon: Dictionary, species: Dictionary, number: int, shown: String) -> Dictionary:
	var raw: Dictionary = {"num": number, "name": shown}
	var slots: Array = (pokemon.get("types", []) as Array).duplicate()
	slots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["slot"]) < int(b["slot"]))
	var types: Array = []
	for slot: Variant in slots:
		types.append(str(((slot as Dictionary)["type"] as Dictionary)["name"]).capitalize())
	raw["types"] = types
	var gender_rate: int = int(species.get("gender_rate", 4))
	match gender_rate:
		-1:
			raw["gender"] = "N"
		0:
			raw["gender"] = "M"
		8:
			raw["gender"] = "F"
		4:
			pass
		_:
			raw["genderRatio"] = {"M": snappedf(1.0 - gender_rate / 8.0, 0.0001), "F": snappedf(gender_rate / 8.0, 0.0001)}
	var stats: Dictionary = {}
	for entry: Variant in pokemon.get("stats", []):
		var stat: String = STATS.get(str(((entry as Dictionary)["stat"] as Dictionary)["name"]), "")
		if not stat.is_empty():
			stats[stat] = int((entry as Dictionary)["base_stat"])
	raw["baseStats"] = stats
	var abilities: Dictionary = {}
	for entry: Variant in pokemon.get("abilities", []):
		var ability: Dictionary = entry as Dictionary
		var slot_key: String = "H" if bool(ability.get("is_hidden", false)) else str(int(ability.get("slot", 1)) - 1)
		abilities[slot_key] = _ability_name(str((ability["ability"] as Dictionary)["name"]))
	raw["abilities"] = abilities
	raw["heightm"] = snappedf(float(pokemon.get("height", 0)) / 10.0, 0.01)
	raw["weightkg"] = snappedf(float(pokemon.get("weight", 0)) / 10.0, 0.01)
	raw["color"] = str((species.get("color", {}) as Dictionary).get("name", "")).capitalize()
	var groups: Array = []
	for group: Variant in species.get("egg_groups", []):
		groups.append(TPokeApi.EGG_GROUPS.get(str((group as Dictionary)["name"]), str((group as Dictionary)["name"]).capitalize()))
	raw["eggGroups"] = groups
	var tags: Array = []
	if bool(species.get("is_mythical", false)):
		tags.append("Mythical")
	elif bool(species.get("is_legendary", false)):
		tags.append("Sub-Legendary")
	for genus: Variant in species.get("genera", []):
		if str(((genus as Dictionary)["language"] as Dictionary)["name"]) == "en" and str((genus as Dictionary)["genus"]) == "Paradox Pokémon":
			tags.append("Paradox")
	if not tags.is_empty():
		raw["tags"] = tags
	if int(stats.get("hp", 0)) == 1:
		raw["maxHP"] = 1
	return raw


## What brings a form on, in Showdown's keys (see the class).
static func _bring_on(raw: Dictionary, form: Dictionary, species: Dictionary, shown: String, form_name_of: Callable) -> void:
	var battle_only: bool = bool(form.get("is_battle_only", false))
	var items: Array = []
	for condition: Variant in form.get("trigger_conditions", []):
		var trigger: Dictionary = condition as Dictionary
		match str(trigger.get("trigger", "")):
			"held-item":
				var item: String = _item_name(str(trigger.get("name", "")))
				if not items.has(item):
					items.append(item)
			"ability":
				raw["requiredAbility"] = _ability_name(str(trigger.get("name", "")))
				raw["battleOnly"] = shown
			"move":
				raw["requiredMove"] = _move_name(str(trigger.get("name", "")))
				raw["battleOnly"] = shown
			"gigantamax-factor":
				var from: String = shown
				if trigger.get("base_form") is Dictionary:
					var base_form: String = str((trigger["base_form"] as Dictionary).get("name", ""))
					var named: String = str(form_name_of.call(base_form))
					if not named.is_empty() and base_form != str(species.get("name", "")):
						from = named
				raw["changesFrom"] = from
				raw["placeholderFor"] = from
				raw["weightkg"] = 0
	if items.size() == 1:
		raw["requiredItem"] = items[0]
	elif items.size() > 1:
		raw["requiredItems"] = items
	if not items.is_empty():
		if battle_only and not bool(form.get("is_mega", false)) and not str(form.get("form_name", "")).contains("primal"):
			raw["battleOnly"] = shown
		elif not battle_only:
			raw["changesFrom"] = shown
	elif not raw.has("battleOnly") and not raw.has("changesFrom") and bool(species.get("forms_switchable", false)):
		raw["changesFrom"] = shown


static func _trigger(form: Dictionary) -> String:
	var conditions: Array = form.get("trigger_conditions", []) as Array
	return str((conditions[0] as Dictionary).get("trigger", "")) if not conditions.is_empty() else ""


## How a form of species `slug` evolves and what into, in Showdown's keys, from the chain's details:
## each detail names the form it comes from (`required_pokemon_form`) and the one it gives
## (`evolved_pokemon_form`); a detail with neither is the species' default form's. Of a form's
## details, the one PokéAPI marks as current (`is_default`), else the newest listed
## (`TPokeApi.method_of`). `names`: Showdown's names of the chain's species by PokéAPI name.
static func evolution_of(slug: String, chain: Dictionary, names: Dictionary[String, String], form: String, is_base: bool, default_form: String) -> Dictionary:
	var raw: Dictionary = {}
	var found: Array = TPokeApi._find(chain.get("chain", {}) as Dictionary, slug, null)
	if found.is_empty():
		return raw
	var node: Dictionary = found[0] as Dictionary
	var evos: Array = []
	for child: Variant in node.get("evolves_to", []):
		var child_slug: String = str(((child as Dictionary)["species"] as Dictionary)["name"])
		var child_shown: String = names.get(child_slug, child_slug.capitalize())
		for detail: Variant in (child as Dictionary).get("evolution_details", []):
			var info: Dictionary = detail as Dictionary
			var source: String = _form_name(info.get("required_pokemon_form"))
			if not (source == form or (source.is_empty() and is_base) or (source == default_form and is_base)):
				continue
			var into: String = _form_name(info.get("evolved_pokemon_form"))
			var into_shown: String = child_shown if into.is_empty() or into == child_slug else TShowdownLayer.showdown_name(into, child_slug, child_shown, false)
			if not into_shown.is_empty() and not evos.has(into_shown):
				evos.append(into_shown)
	if not evos.is_empty():
		raw["evos"] = evos
	if found[1] == null:
		return raw
	var parent: Dictionary = found[1] as Dictionary
	var parent_slug: String = str((parent["species"] as Dictionary)["name"])
	var parent_shown: String = names.get(parent_slug, parent_slug.capitalize())
	var chosen: Dictionary = {}
	for detail: Variant in node.get("evolution_details", []):
		var info: Dictionary = detail as Dictionary
		var into: String = _form_name(info.get("evolved_pokemon_form"))
		if not (into == form or (into.is_empty() and is_base)):
			continue
		if chosen.is_empty() or bool(info.get("is_default", false)):
			chosen = info
	if chosen.is_empty():
		return raw
	var from: String = _form_name(chosen.get("required_pokemon_form"))
	raw["prevo"] = parent_shown if from.is_empty() or from == parent_slug else TShowdownLayer.showdown_name(from, parent_slug, parent_shown, false)
	var method: Dictionary = TPokeApi.method_of(chosen)
	if not str(method.get("evo_type", "")).is_empty():
		raw["evoType"] = method["evo_type"]
	if int(method.get("evo_level", 0)) > 0:
		raw["evoLevel"] = int(method["evo_level"])
	if not str(method.get("evo_item", "")).is_empty():
		raw["evoItem"] = _item_name(str(method["evo_item"]))
	if not str(method.get("evo_move", "")).is_empty():
		raw["evoMove"] = _move_name(str(method["evo_move"]))
	if not str(method.get("evo_condition", "")).is_empty():
		raw["evoCondition"] = method["evo_condition"]
	if chosen.get("region") is Dictionary:
		raw["evoRegion"] = str((chosen["region"] as Dictionary).get("name", "")).capitalize()
	return raw


static func _form_name(link: Variant) -> String:
	return str((link as Dictionary).get("name", "")) if link is Dictionary else ""


## A variety's learnset in Showdown's sources ("9L24", "9M"), of the newest main game it is in.
func learnset_of(pokemon: Dictionary, showdown_id: String) -> Dictionary:
	var skipped: PackedStringArray = PackedStringArray()
	var lists: Dictionary = TPokeApi.learnset_of(pokemon, skipped)
	if not skipped.is_empty():
		skipped_moves[showdown_id] = skipped
	var generation: String = GENERATIONS.get(TPokeApi.learnset_game(pokemon), "9")
	var out: Dictionary = {}
	for kind: String in LEARN_LETTERS:
		for entry: Variant in lists.get(kind, []):
			var move: String = str((entry as Array)[1]) if entry is Array else str(entry)
			var source: String = generation + LEARN_LETTERS[kind] + (str(int((entry as Array)[0])) if entry is Array else "")
			if not out.has(move):
				out[move] = []
			(out[move] as Array).append(source)
	return out


## Asks PokéAPI at once (`TPokeApi.prefetch`) for what `build` reads of a species: its chain and
## varieties, then the chain's species and the varieties' forms; `build` then reads them kept.
func _prefetch_all(species: Dictionary) -> void:
	var first: PackedStringArray = PackedStringArray()
	if species.get("evolution_chain") is Dictionary:
		first.append(str((species["evolution_chain"] as Dictionary)["url"]))
	for variety: Variant in species.get("varieties", []):
		first.append(str(((variety as Dictionary)["pokemon"] as Dictionary)["url"]))
	await api.prefetch(first)
	var second: PackedStringArray = PackedStringArray()
	var chain: Variant = TPokeApi.from_cache(first[0]) if not first.is_empty() and species.get("evolution_chain") is Dictionary else null
	var pending: Array = [(chain as Dictionary).get("chain", {})] if chain is Dictionary else []
	while not pending.is_empty():
		var node: Dictionary = pending.pop_back() as Dictionary
		if node.is_empty():
			continue
		second.append(str((node["species"] as Dictionary)["url"]))
		pending.append_array(node.get("evolves_to", []) as Array)
	for path: String in first:
		var pokemon: Variant = TPokeApi.from_cache(path)
		if pokemon is Dictionary:
			for form: Variant in (pokemon as Dictionary).get("forms", []):
				second.append(str((form as Dictionary)["url"]))
	await api.prefetch(second)


## Showdown's names of the species of `species`' evolution chain, by PokéAPI name.
func _chain_names(species: Dictionary) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	if not species.get("evolution_chain") is Dictionary:
		return out
	var chain: Dictionary = await _answer(str((species["evolution_chain"] as Dictionary)["url"])) as Dictionary
	var pending: Array = [chain.get("chain", {})]
	while not pending.is_empty():
		var node: Dictionary = pending.pop_back() as Dictionary
		if node.is_empty():
			continue
		var link: Dictionary = node["species"] as Dictionary
		var other: Dictionary = await _answer(str(link["url"])) as Dictionary
		out[str(link["name"])] = TShowdownLayer.species_name(str(link["name"]), TPokeApi.english_name(other)) if not other.is_empty() else str(link["name"]).capitalize()
		pending.append_array(node.get("evolves_to", []) as Array)
	return out


func _answer(path: String) -> Variant:
	var kept: Variant = TPokeApi.from_cache(path)
	if kept != null:
		return kept
	var fetched: Variant = await api.get_json(path)
	if _tree != null:
		await _tree.create_timer(PAUSE).timeout
	return fetched if fetched != null else {}


static func _ability_name(api_name: String) -> String:
	var ability: BattleAbility = BattleDex.get_ability(BattleUtils.to_id(api_name))
	return ability.name if ability != null else TShowdownLayer.title(api_name).replace("-", " ")


static func _item_name(api_name: String) -> String:
	var id: String = BattleUtils.to_id(api_name).trim_suffix("held")
	var item: BattleItem = BattleDex.get_item(id)
	return item.name if item != null else TShowdownLayer.title(api_name).replace("-", " ")


static func _move_name(api_name: String) -> String:
	var move: BattleMove = BattleDex.get_move(TPokeApi.move_id(api_name))
	return move.name if move != null else TShowdownLayer.title(api_name).replace("-", " ")
