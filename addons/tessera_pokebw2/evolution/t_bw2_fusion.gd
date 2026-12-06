class_name TBw2Fusion
extends RefCounted
## Fusions out of battle: a species that takes another Pokémon of the party into itself with a key
## item (Kyurem with Reshiram or Zekrom and the DNA Splicers, as Black 2 and White 2; Necrozma with
## Solgaleo or Lunala and the N-Solarizer or N-Lunarizer; Calyrex with Glastrier or Spectrier and the
## Reins of Unity). Using the item on the species asks for the partner on the party screen: the
## species becomes the fused form (`result`), the partner leaves the party and is kept inside it
## (`TPokemon.fused`, saved with it), and the moves of the fusion change (`moves`: Kyurem's Glaciate
## becomes Freeze Shock or Ice Burn, Scary Face Fusion Bolt or Fusion Flare). Using the item on the
## fused Pokémon separates them when the party has room, the moves going back.
##
## Each fusion is {partner, item (its name), result, moves ({move id: move id while fused})}, kept on
## the base species: Tessera's in `TABLE`, a project's in its `data/species/<id>.json` field
## `fusions` (the Creatures module's Fusion page), which replaces Tessera's list for that species.

const TABLE: String = "res://addons/tessera_pokebw2/species/fusions.json"
const FIELD: String = "fusions"
## The field effect of the fusion items (B2W2's DNA Splicers: field use 28).
const EFFECT: StringName = &"bw2_field_28"
const KEY_PARTNER: String = "BW2_FUSION_PICK_PARTNER"
const KEY_FUSED: StringName = &"BW2_FUSION_FUSED"
const KEY_SEPARATED: StringName = &"BW2_FUSION_SEPARATED"
const KEY_NO_ROOM: StringName = &"BW2_FUSION_NO_ROOM"
const KEY_NO_EFFECT: StringName = &"BW2_EVOLUTION_NO_EFFECT"

static var _table: Dictionary = {}
static var _read: bool = false
static var _items: Dictionary[String, bool] = {}
static var _items_read: bool = false


static func register() -> void:
	TItemUse.register(EFFECT, use_item)


## Tessera's fusions, by base species.
static func table() -> Dictionary:
	if not _read:
		_read = true
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLE)) if FileAccess.file_exists(TABLE) else null
		_table = parsed as Dictionary if parsed is Dictionary else {}
	return _table


## Whether `item_id` fuses some species (Tessera's or the project's fusions): `TBw2Items` gives it the
## fusion field effect, whatever item it is.
static func is_fusion_item(item_id: String) -> bool:
	if not _items_read:
		_items_read = true
		_items = {}
		var bases: PackedStringArray = PackedStringArray(table().keys())
		if DirAccess.dir_exists_absolute(TSpeciesOverrides.DIR):
			for file: String in DirAccess.get_files_at(TSpeciesOverrides.DIR):
				if file.get_extension() == "json" and TSpeciesOverrides.data(file.get_basename()).has(FIELD):
					bases.append(str(TSpeciesOverrides.data(file.get_basename()).get("name", file.get_basename())))
		for base: String in bases:
			for found: Dictionary in fusions_of(base):
				_items[BattleUtils.to_id(str(found.get("item", "")))] = true
	return _items.has(BattleUtils.to_id(item_id))


## Forgets what was read (tests, after the project's files changed).
static func forget() -> void:
	_read = false
	_items_read = false


## The fusions of a base species: the project's when it has them, else Tessera's.
static func fusions_of(species_name: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var project: Dictionary = TSpeciesOverrides.data(species_name)
	var list: Variant = project.get(FIELD) if project.has(FIELD) else table().get(species_name, [])
	for entry: Variant in list as Array if list is Array else []:
		if entry is Dictionary:
			out.append(entry as Dictionary)
	return out


## The fusion of `base` with `partner_species` by `item_id`, {} when there is none.
static func fusion(base: String, partner_species: String, item_id: String) -> Dictionary:
	for found: Dictionary in fusions_of(base):
		if str(found.get("partner", "")) == partner_species and BattleUtils.to_id(str(found.get("item", ""))) == BattleUtils.to_id(item_id):
			return found
	return {}


## Whether `item_id` fuses `pokemon` with something, or separates it.
static func works_on(pokemon: TPokemon, item_id: String) -> bool:
	if pokemon == null or pokemon.egg:
		return false
	if not pokemon.fused.is_empty():
		return not fusion(str(pokemon.fused.get("fused_from", "")), str(pokemon.fused.get("species", "")), item_id).is_empty()
	for found: Dictionary in fusions_of(pokemon.species):
		if BattleUtils.to_id(str(found.get("item", ""))) == BattleUtils.to_id(item_id):
			return true
	return false


## Fuses `partner` (taken out of `party`) into `pokemon` by `item_id`. False when they do not fuse so.
static func fuse(pokemon: TPokemon, partner: TPokemon, item_id: String, party: TParty) -> bool:
	if pokemon == null or partner == null or pokemon == partner or not pokemon.fused.is_empty():
		return false
	var found: Dictionary = fusion(pokemon.species, partner.species, item_id)
	if found.is_empty():
		return false
	var index: int = party.members.find(partner)
	if index >= 0:
		party.remove(index)
	var kept: Dictionary = partner.to_dict()
	kept["fused_from"] = pokemon.species
	pokemon.fused = kept
	_change(pokemon, str(found.get("result", pokemon.species)), found.get("moves", {}) as Dictionary, false)
	return true


## Separates a fused `pokemon`: its partner comes back into `party`. False when it is not fused or the
## party is full.
static func separate(pokemon: TPokemon, party: TParty) -> bool:
	if pokemon == null or pokemon.fused.is_empty() or party.is_full():
		return false
	var base: String = str(pokemon.fused.get("fused_from", ""))
	var partner: TPokemon = TPokemon.from_dict(pokemon.fused)
	var found: Dictionary = {}
	for candidate: Dictionary in fusions_of(base):
		if partner != null and str(candidate.get("partner", "")) == partner.species:
			found = candidate
	pokemon.fused = {}
	_change(pokemon, base, found.get("moves", {}) as Dictionary, true)
	if partner != null:
		party.add(partner)
	return true


static func _change(pokemon: TPokemon, into: String, moves: Dictionary, back: bool) -> void:
	var old_max: int = pokemon.max_hp()
	pokemon.species = into
	TBw2Pokedex.shared().register_owned(pokemon)
	if pokemon.hp > 0:
		pokemon.hp = clampi(pokemon.hp + pokemon.max_hp() - old_max, 1, pokemon.max_hp())
	for i: int in pokemon.moves.size():
		for from: Variant in moves:
			var a: String = str(moves[from]) if back else str(from)
			var b: String = str(from) if back else str(moves[from])
			if pokemon.moves[i] == a:
				pokemon.moves[i] = b
				pokemon.move_pp[i] = pokemon.move_max_pp(i)


## `TItemUse` handler of the fusion items: the party screen asks for the Pokémon; a fused one is
## separated, one that fuses with this item asks for its partner. Key items, never used up.
static func use_item(screen: TGameScreen, item: TItem) -> bool:
	var tree: SceneTree = screen.get_tree()
	var party: TParty = TParty.current()
	if party.is_empty():
		await TMessage.show(tree, str(TranslationServer.translate(TBw2ItemEffects.KEY_NO_POKEMON)))
		return false
	var pokemon: TPokemon = await _choose(screen, TBw2ItemEffects.KEY_PROMPT)
	if pokemon == null:
		return false
	if not works_on(pokemon, str(item.id)):
		await TMessage.show(tree, str(TranslationServer.translate(KEY_NO_EFFECT)))
		return false
	if not pokemon.fused.is_empty():
		if party.is_full():
			await TMessage.show(tree, str(TranslationServer.translate(KEY_NO_ROOM)))
			return false
		separate(pokemon, party)
		var partner_back: TPokemon = party.at(party.size() - 1)
		await TMessage.show(tree, str(TranslationServer.translate(KEY_SEPARATED)).format({"pokemon": pokemon.species_name(), "partner": partner_back.species_name()}))
		return true
	var partner: TPokemon = await _choose(screen, KEY_PARTNER)
	if partner == null:
		return false
	var before: String = pokemon.species_name()
	if not fuse(pokemon, partner, str(item.id), party):
		await TMessage.show(tree, str(TranslationServer.translate(KEY_NO_EFFECT)))
		return false
	await TMessage.show(tree, str(TranslationServer.translate(KEY_FUSED)).format({"pokemon": before, "partner": partner.species_name()}))
	return true


static func _choose(screen: TGameScreen, prompt: String) -> TPokemon:
	var chooser: TGameScreen = screen.open(TBw2ItemEffects.PARTY_SCREEN, {"mode": "choose", "prompt": prompt})
	if chooser == null:
		return null
	var chosen: Variant = await chooser.closed
	await screen.get_tree().process_frame
	return TParty.current().at(int(chosen)) if chosen is int else null
