class_name TBw2Debug
extends RefCounted
## The Pokémon entries of the debug menu (`TDebugMenu`): create, read, change and delete the
## party's Pokémon and the bag's items, and change the money. Every list is built when its submenu
## opens, so it always shows the current party and bag. Long lists (species, moves, items) are
## split by first letter.

const SECTION: String = "DEBUG_SECTION_POKEMON"
const PARTY: StringName = &"pokebw2.party"
const BAG: StringName = &"pokebw2.bag"
const MONEY: StringName = &"pokebw2.money"
const HEAL: StringName = &"pokebw2.heal"
const FOLLOWERS: StringName = &"pokebw2.followers"
const FOLLOWERS_ORDER: int = 240
const PARTY_ORDER: int = 200
const BAG_ORDER: int = 210
const MONEY_ORDER: int = 220
const HEAL_ORDER: int = 230
const SURF: StringName = &"pokebw2.surf"
const SURF_ORDER: int = 250
const WILD_BATTLE: StringName = &"pokebw2.wild_battle"
const WILD_BATTLE_ORDER: int = 260
const WILD_LEVELS: PackedInt32Array = [2, 5, 10, 20, 50, 100]
const SAMPLE_WILD_SPECIES: String = "Patrat"
const SAMPLE_WILD_LEVEL: int = 3
const NEW_LEVEL: int = 50
const LETTER_SPLIT: int = 40
const QUANTITIES: PackedInt32Array = [1, 10, 99]
const LEVEL_STEPS: PackedInt32Array = [1, 10, -1, -10]
const LEVEL_PRESETS: PackedInt32Array = [5, 50, 100]
const MONEY_STEPS: PackedInt32Array = [1000, 100000, -1000]
const STATUSES: PackedStringArray = ["", "brn", "par", "slp", "frz", "psn", "tox"]


static func register() -> void:
	var party: TDebugMenu.Entry = TDebugMenu.register_menu(PARTY, "DEBUG_BW2_PARTY", SECTION, party_entries, PARTY_ORDER)
	party.status = party_status
	var bag: TDebugMenu.Entry = TDebugMenu.register_menu(BAG, "DEBUG_BW2_BAG", SECTION, bag_entries, BAG_ORDER)
	bag.status = bag_status
	var money: TDebugMenu.Entry = TDebugMenu.register_menu(MONEY, "DEBUG_BW2_MONEY", SECTION, money_entries, MONEY_ORDER)
	money.status = money_status
	TDebugMenu.register(HEAL, "DEBUG_BW2_HEAL_ALL", SECTION, heal_all, HEAL_ORDER)
	var surf: TDebugMenu.Entry = TDebugMenu.register(SURF, "DEBUG_BW2_SURF", SECTION, toggle_surf, SURF_ORDER)
	surf.status = surf_status
	TDebugMenu.register_menu(WILD_BATTLE, "DEBUG_BW2_WILD_BATTLE", SECTION, wild_battle_entries, WILD_BATTLE_ORDER)
	var followers: TDebugMenu.Entry = TDebugMenu.register_menu(FOLLOWERS, "DEBUG_BW2_FOLLOWERS", SECTION, follower_entries, FOLLOWERS_ORDER)
	followers.status = follower_status
	TBw2EncounterDebug.register()
	register_samples()


## The module's screens in the debug menu's "Open screen", each with sample data.
static func register_samples() -> void:
	TDebugBuiltin.register_sample("party · field", &"party", sample_party.bind("field"))
	TDebugBuiltin.register_sample("party · choose", &"party", sample_party.bind("choose"))
	TDebugBuiltin.register_sample("summary", &"summary", sample_summary)
	TDebugBuiltin.register_sample("name_input · nickname", &"name_input", sample_nickname)
	TDebugBuiltin.register_sample("season_banner", TBw2Season.SCREEN_ID, sample_season)
	TDebugBuiltin.register_sample("field_move_cut_in", TBw2FieldMove.SCREEN_ID, sample_cut_in)
	TDebugBuiltin.register_sample("battle · wild", TBw2WildBattle.SCREEN_ID, sample_wild_battle)
	TDebugBuiltin.register_sample("encounter_transition · grass", TBw2Encounters.SCREEN_ID, sample_transition.bind(TBw2EncounterTransition.Effect.GRASS))
	TDebugBuiltin.register_sample("encounter_transition · dark grass", TBw2Encounters.SCREEN_ID, sample_transition.bind(TBw2EncounterTransition.Effect.DARK_GRASS))
	TDebugBuiltin.register_sample("encounter_transition · water", TBw2Encounters.SCREEN_ID, sample_transition.bind(TBw2EncounterTransition.Effect.WATER))
	TDebugBuiltin.register_sample("encounter_transition · cave", TBw2Encounters.SCREEN_ID, sample_transition.bind(TBw2EncounterTransition.Effect.CAVE))


## The party, with one Pokémon added first when it is empty, so its screens have something to show.
static func sample_party_members() -> TParty:
	var party: TParty = TParty.current()
	if party.is_empty():
		party.add(TPokemon.create("Snivy", 5))
		notify_party()
	return party


static func sample_party(tree: SceneTree, mode: String) -> Variant:
	sample_party_members()
	TGameScreens.open(tree, &"party", {"mode": mode})
	return null


static func sample_summary(tree: SceneTree) -> Variant:
	sample_party_members()
	TGameScreens.open(tree, &"summary", {"index": 0})
	return null


static func sample_nickname(tree: SceneTree) -> Variant:
	TBw2NameInput.ask_nickname(tree, sample_party_members().at(0))
	return null


static func sample_season(_tree: SceneTree) -> Variant:
	var map: TesseraMap = TDebugBuiltin.current_map()
	if map == null:
		return text("DEBUG_BW2_SAMPLE_NEEDS_MAP")
	var now: int = TBw2Season.current()
	TBw2Season.show_banner(map, TBw2Season.next(now), TBw2Season.next(now))
	return null


## A wild battle against a Patrat of level 3 on the current map (or over the screen without one).
static func sample_wild_battle(_tree: SceneTree) -> Variant:
	sample_party_members()
	return start_wild_battle(SAMPLE_WILD_SPECIES, SAMPLE_WILD_LEVEL)


## Species (by letter), then a level: a wild battle against it on the current map.
static func wild_battle_entries() -> Array[TDebugMenu.Entry]:
	return letter_entries(species_ids(), wild_species_leaf)


static func wild_species_leaf(id: String) -> TDebugMenu.Entry:
	var species: BattleSpecies = BattleDex.get_species(id)
	return menu_named(species.name if species != null else id, wild_level_entries.bind(id))


static func wild_level_entries(species_id: String) -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	for level: int in WILD_LEVELS:
		list.append(TDebugMenu.make("DEBUG_BW2_WILD_LEVEL", start_wild_battle.bind(species_id, level), {"level": level}))
	return list


static func start_wild_battle(species_id: String, level: int) -> String:
	if TParty.current().first_able() < 0:
		return text("DEBUG_BW2_WILD_NO_PARTY")
	var wild: TPokemon = TPokemon.create(species_id, level)
	if wild == null:
		return text("DEBUG_BW2_UNKNOWN", {"id": species_id})
	var map: TesseraMap = TDebugBuiltin.current_map()
	var by: TesseraActor = map.get_players()[0] if map != null and not map.get_players().is_empty() else null
	TGameScreens.close_all()
	TBw2WildBattle.start(map, by, [wild] as Array[TPokemon], {"terrain": TBw2WildBattle.TERRAIN_GRASS})
	return text("DEBUG_BW2_WILD_STARTED", {"name": wild.species_name(), "level": level})


static func sample_cut_in(tree: SceneTree) -> Variant:
	TGameScreens.close_all()
	TBw2FieldMove.show_cut_in(tree, sample_party_members().at(0))
	return null


## The wild battle transition over whatever is shown; it fades away again once it has covered the
## screen.
static func sample_transition(tree: SceneTree, effect: TBw2EncounterTransition.Effect) -> Variant:
	TGameScreens.close_all()
	var transition: TBw2EncounterTransition = TBw2EncounterTransition.start(tree, effect)
	if transition != null:
		transition.covered.connect(transition.release)
	return null


static func surf_player() -> TesseraPlayer:
	var map: TesseraMap = TDebugBuiltin.current_map()
	if map == null or map.get_players().is_empty():
		return null
	return map.get_players()[0]


static func surf_status() -> String:
	var player: TesseraPlayer = surf_player()
	return TDebugBuiltin.on_off(player != null and player.actor != null and player.actor.swimming)


## Puts the player on the nearest water, surfing, or back on the nearest land.
static func toggle_surf() -> String:
	var player: TesseraPlayer = surf_player()
	if player == null or player.actor == null:
		return text("DEBUG_BW2_SAMPLE_NEEDS_MAP")
	if player.actor.swimming:
		return text("DEBUG_BW2_SURF_LANDED") if TSurf.place_on_land(player) else text("DEBUG_BW2_SURF_NO_LAND")
	return text("DEBUG_BW2_SURF_ON") if TSurf.place_on_water(player) else text("DEBUG_BW2_SURF_NO_WATER")


static func text(key: String, values: Dictionary = {}) -> String:
	return String(TranslationServer.translate(StringName(key))).format(values)


static func notify_party() -> void:
	TParty.current().changed.emit()


## Closes the submenu on top (after its subject is gone: a deleted Pokémon, an emptied slot).
static func leave() -> void:
	var top: TGameScreen = TGameScreens.top()
	if top != null and top.screen_id == TDebugMenu.SCREEN_ID:
		top.close()


static func party_status() -> String:
	return "%d/%d" % [TParty.current().size(), TParty.MAX_SIZE]


static func bag_status() -> String:
	return str(TBag.current().item_count())


static func money_status() -> String:
	return str(TBag.current().money)


static func heal_all() -> String:
	TParty.current().heal_all()
	notify_party()
	return text("DEBUG_BW2_HEALED")


static func party_entries() -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	var party: TParty = TParty.current()
	for index: int in party.size():
		var pokemon: TPokemon = party.at(index)
		var label: String = "%d. %s  Lv.%d  %d/%d" % [index + 1, pokemon.display_name(), pokemon.level, pokemon.hp, pokemon.max_hp()]
		list.append(menu_named(label, member_entries.bind(index)))
	if not party.is_full():
		list.append(menu_keyed("DEBUG_BW2_ADD_POKEMON", letter_entries.bind(species_ids(), species_leaf.bind(add_species))))
	list.append(TDebugMenu.make("DEBUG_BW2_CLEAR_PARTY", clear_party))
	return list


static func clear_party() -> String:
	TParty.current().clear()
	notify_party()
	return text("DEBUG_BW2_PARTY_CLEARED")


static func species_ids() -> PackedStringArray:
	return BattleDex.get_all_ids("species")


static func add_species(species_id: String) -> String:
	var party: TParty = TParty.current()
	if party.is_full():
		return text("DEBUG_BW2_PARTY_FULL")
	var pokemon: TPokemon = TPokemon.create(species_id, NEW_LEVEL)
	if pokemon == null:
		return text("DEBUG_BW2_UNKNOWN", {"id": species_id})
	pokemon.ot_name = text("DEBUG_BW2_OT")
	party.add(pokemon)
	notify_party()
	return text("DEBUG_BW2_ADDED", {"name": pokemon.display_name(), "level": pokemon.level})


static func member(index: int) -> TPokemon:
	var party: TParty = TParty.current()
	return party.at(index) if party.has_index(index) else null


static func member_entries(index: int) -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return list
	list.append(with_status(TDebugMenu.make("DEBUG_BW2_INFO", info.bind(index)), info.bind(index)))
	for step: int in LEVEL_STEPS:
		list.append(with_status(TDebugMenu.make("DEBUG_BW2_LEVEL_STEP", change_level.bind(index, step), {"step": "%+d" % step}), level_status.bind(index)))
	for preset: int in LEVEL_PRESETS:
		list.append(TDebugMenu.make("DEBUG_BW2_LEVEL_SET", set_level.bind(index, preset), {"level": preset}))
	list.append(TDebugMenu.make("DEBUG_BW2_HEAL", heal.bind(index)))
	list.append(TDebugMenu.make("DEBUG_BW2_FAINT", faint.bind(index)))
	list.append(with_status(menu_keyed("DEBUG_BW2_STATUS", status_entries.bind(index)), status_of.bind(index)))
	list.append(with_status(TDebugMenu.make("DEBUG_BW2_SHINY", toggle_shiny.bind(index)), shiny_status.bind(index)))
	list.append(with_status(TDebugMenu.make("DEBUG_BW2_GENDER", cycle_gender.bind(index)), gender_status.bind(index)))
	list.append(with_status(menu_keyed("DEBUG_BW2_NATURE", nature_entries.bind(index)), nature_status.bind(index)))
	list.append(with_status(menu_keyed("DEBUG_BW2_HELD_ITEM", held_entries.bind(index)), held_status.bind(index)))
	list.append(menu_keyed("DEBUG_BW2_MOVES", move_slot_entries.bind(index)))
	list.append(TDebugMenu.make("DEBUG_BW2_IVS_MAX", set_ivs.bind(index, TPokemon.MAX_IV)))
	list.append(TDebugMenu.make("DEBUG_BW2_IVS_ZERO", set_ivs.bind(index, 0)))
	list.append(TDebugMenu.make("DEBUG_BW2_EVS_ZERO", clear_evs.bind(index)))
	list.append(menu_keyed("DEBUG_BW2_SPECIES", letter_entries.bind(species_ids(), species_leaf.bind(change_species.bind(index)))))
	list.append(TDebugMenu.make("DEBUG_BW2_MOVE_UP", reorder.bind(index, -1)))
	list.append(TDebugMenu.make("DEBUG_BW2_MOVE_DOWN", reorder.bind(index, 1)))
	list.append(TDebugMenu.make("DEBUG_BW2_DUPLICATE", duplicate_member.bind(index)))
	list.append(TDebugMenu.make("DEBUG_BW2_DELETE", delete_member.bind(index)))
	return list


static func info(index: int) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return ""
	var stats: Dictionary[String, int] = pokemon.stats()
	return "%s %s  %d/%d/%d/%d/%d" % [pokemon.species, pokemon.nature, stats.get("atk", 0), stats.get("def", 0), stats.get("spa", 0), stats.get("spd", 0), stats.get("spe", 0)]


static func level_status(index: int) -> String:
	var pokemon: TPokemon = member(index)
	return "Lv.%d" % pokemon.level if pokemon != null else ""


static func change_level(index: int, step: int) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return ""
	return set_level(index, pokemon.level + step)


static func set_level(index: int, new_level: int) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return ""
	pokemon.set_level(new_level)
	pokemon.experience = pokemon.experience_at(pokemon.level)
	notify_party()
	return text("DEBUG_BW2_LEVEL_NOW", {"name": pokemon.display_name(), "level": pokemon.level})


static func heal(index: int) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return ""
	pokemon.heal()
	notify_party()
	return text("DEBUG_BW2_HEALED")


static func faint(index: int) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return ""
	pokemon.hp = 0
	pokemon.status = ""
	notify_party()
	return text("DEBUG_BW2_FAINTED", {"name": pokemon.display_name()})


static func status_of(index: int) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null or pokemon.status.is_empty():
		return "-"
	return pokemon.status.to_upper()


static func status_entries(index: int) -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	for code: String in STATUSES:
		list.append(TDebugMenu.make_named(code.to_upper() if not code.is_empty() else "-", set_status.bind(index, code)))
	return list


static func set_status(index: int, code: String) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return ""
	pokemon.status = code
	notify_party()
	return status_of(index)


static func shiny_status(index: int) -> String:
	var pokemon: TPokemon = member(index)
	return TDebugBuiltin.on_off(pokemon != null and pokemon.shiny)


static func toggle_shiny(index: int) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return ""
	pokemon.shiny = not pokemon.shiny
	notify_party()
	return shiny_status(index)


static func gender_status(index: int) -> String:
	var pokemon: TPokemon = member(index)
	return pokemon.gender if pokemon != null else ""


static func cycle_gender(index: int) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return ""
	match pokemon.gender:
		"M":
			pokemon.gender = "F"
		"F":
			pokemon.gender = "N"
		_:
			pokemon.gender = "M"
	notify_party()
	return pokemon.gender


static func nature_status(index: int) -> String:
	var pokemon: TPokemon = member(index)
	return pokemon.nature if pokemon != null else ""


static func nature_entries(index: int) -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	for nature: String in TPokemon.NATURES:
		list.append(TDebugMenu.make_named(nature, set_nature.bind(index, nature)))
	return list


static func set_nature(index: int, nature: String) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return ""
	pokemon.nature = nature
	notify_party()
	return nature


static func held_status(index: int) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null or pokemon.item.is_empty():
		return "-"
	return item_name(pokemon.item)


static func held_entries(index: int) -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	list.append(TDebugMenu.make("DEBUG_BW2_NO_ITEM", set_held.bind(index, "")))
	list.append_array(letter_entries(holdable_ids(), held_leaf.bind(index)))
	return list


static func holdable_ids() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for id: String in TItems.ids():
		var item: TItem = TItems.item(StringName(id))
		if item != null and item.holdable:
			out.append(id)
	return out


static func set_held(item_id: String, index: int) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return ""
	pokemon.item = item_id
	notify_party()
	return held_status(index)


static func move_slot_entries(index: int) -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return list
	for slot: int in TPokemon.MAX_MOVES:
		var known: String = pokemon.move_name(slot) if slot < pokemon.moves.size() else "-"
		list.append(menu_named("%d. %s" % [slot + 1, known], move_choice_entries.bind(index, slot)))
	list.append(TDebugMenu.make("DEBUG_BW2_RESTORE_PP", restore_pp.bind(index)))
	return list


static func move_choice_entries(index: int, slot: int) -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	list.append(TDebugMenu.make("DEBUG_BW2_FORGET_MOVE", forget_move.bind(index, slot)))
	list.append_array(letter_entries(BattleDex.get_all_ids("moves"), move_leaf.bind(index, slot)))
	return list


static func set_move(move_id: String, index: int, slot: int) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return ""
	if pokemon.knows_move(move_id):
		return text("DEBUG_BW2_KNOWS_MOVE")
	var replaced: int = slot if slot < pokemon.moves.size() else -1
	pokemon.learn_move(move_id, replaced)
	pokemon.restore_pp()
	notify_party()
	return text("DEBUG_BW2_LEARNED", {"name": pokemon.display_name(), "move": BattleDex.get_move(move_id).name if BattleDex.get_move(move_id) != null else move_id})


static func forget_move(index: int, slot: int) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null or slot >= pokemon.moves.size() or pokemon.moves.size() <= 1:
		return text("DEBUG_BW2_LAST_MOVE")
	pokemon.moves.remove_at(slot)
	if slot < pokemon.move_pp.size():
		pokemon.move_pp.remove_at(slot)
	if slot < pokemon.pp_ups.size():
		pokemon.pp_ups.remove_at(slot)
	notify_party()
	leave()
	return text("DEBUG_BW2_FORGOT")


static func restore_pp(index: int) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return ""
	pokemon.restore_pp()
	notify_party()
	return text("DEBUG_BW2_HEALED")


static func set_ivs(index: int, value: int) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return ""
	for stat: String in TPokemon.STATS:
		pokemon.ivs[stat] = value
	pokemon.hp = mini(pokemon.hp, pokemon.max_hp()) if pokemon.hp > 0 else 0
	notify_party()
	return info(index)


static func clear_evs(index: int) -> String:
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return ""
	for stat: String in TPokemon.STATS:
		pokemon.evs[stat] = 0
	pokemon.hp = mini(pokemon.hp, pokemon.max_hp()) if pokemon.hp > 0 else 0
	notify_party()
	return info(index)


static func change_species(species_id: String, index: int) -> String:
	var pokemon: TPokemon = member(index)
	var entry: BattleSpecies = BattleDex.get_species(species_id)
	if pokemon == null or entry == null:
		return text("DEBUG_BW2_UNKNOWN", {"id": species_id})
	pokemon.species = entry.name
	pokemon.hp = pokemon.max_hp() if pokemon.hp > 0 else 0
	notify_party()
	return text("DEBUG_BW2_ADDED", {"name": pokemon.display_name(), "level": pokemon.level})


static func reorder(index: int, step: int) -> String:
	var party: TParty = TParty.current()
	var target: int = index + step
	if not party.has_index(target):
		return ""
	party.swap(index, target)
	notify_party()
	leave()
	return text("DEBUG_BW2_MOVED")


static func duplicate_member(index: int) -> String:
	var party: TParty = TParty.current()
	var pokemon: TPokemon = member(index)
	if pokemon == null:
		return ""
	if party.is_full():
		return text("DEBUG_BW2_PARTY_FULL")
	party.add(pokemon.duplicate_pokemon())
	notify_party()
	return text("DEBUG_BW2_ADDED", {"name": pokemon.display_name(), "level": pokemon.level})


static func delete_member(index: int) -> String:
	var party: TParty = TParty.current()
	var gone: TPokemon = party.remove(index)
	notify_party()
	leave()
	return text("DEBUG_BW2_DELETED", {"name": gone.display_name() if gone != null else ""})


static func bag_entries() -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	var bag: TBag = TBag.current()
	for pocket: TItemPocket in TItems.pockets():
		var label: String = "%s (%d)" % [text(pocket.title_key), bag.slot_count(pocket.id)]
		list.append(menu_named(label, pocket_entries.bind(pocket.id)))
	list.append(TDebugMenu.make("DEBUG_BW2_CLEAR_BAG", clear_bag))
	return list


static func pocket_entries(pocket_id: StringName) -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	var bag: TBag = TBag.current()
	for id: StringName in bag.items_in(pocket_id):
		var row: TDebugMenu.Entry = menu_named(item_name(String(id)), held_item_entries.bind(id))
		row.status = count_status.bind(id)
		list.append(row)
	list.append(menu_keyed("DEBUG_BW2_ADD_ITEM", letter_entries.bind(pocket_item_ids(pocket_id), item_leaf)))
	return list


static func pocket_item_ids(pocket_id: StringName) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for id: String in TItems.ids():
		if TItems.pocket_of(StringName(id)) == pocket_id:
			out.append(id)
	return out


static func count_status(id: StringName) -> String:
	return "x%d" % TBag.current().count(id)


static func held_item_entries(id: StringName) -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	for quantity: int in QUANTITIES:
		list.append(with_status(TDebugMenu.make("DEBUG_BW2_ADD_N", add_item.bind(id, quantity), {"n": quantity}), count_status.bind(id)))
	for quantity: int in QUANTITIES:
		list.append(TDebugMenu.make("DEBUG_BW2_REMOVE_N", remove_item.bind(id, quantity), {"n": quantity}))
	list.append(TDebugMenu.make("DEBUG_BW2_REMOVE_ALL", remove_all.bind(id)))
	return list


static func add_item(id: StringName, quantity: int) -> String:
	var bag: TBag = TBag.current()
	var room: int = bag.room_for(id)
	var added: int = mini(room, quantity)
	if added <= 0 or not bag.add(id, added):
		return text("DEBUG_BW2_NO_ROOM")
	return text("DEBUG_BW2_ITEM_COUNT", {"item": item_name(String(id)), "count": bag.count(id)})


static func remove_item(id: StringName, quantity: int) -> String:
	var bag: TBag = TBag.current()
	var taken: int = mini(bag.count(id), quantity)
	if taken > 0:
		bag.remove(id, taken)
	if bag.count(id) == 0:
		leave()
	return text("DEBUG_BW2_ITEM_COUNT", {"item": item_name(String(id)), "count": bag.count(id)})


static func remove_all(id: StringName) -> String:
	return remove_item(id, TBag.current().count(id))


static func clear_bag() -> String:
	var bag: TBag = TBag.current()
	var money: int = bag.money
	bag.clear()
	bag.set_money(money)
	return text("DEBUG_BW2_BAG_CLEARED")


static func follower_status() -> String:
	return str(TBw2Followers.count())


static func follower_entries() -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	for n: int in range(0, TBw2Followers.MAX_COUNT + 1):
		list.append(TDebugMenu.make("DEBUG_BW2_FOLLOWERS_SET", set_followers.bind(n), {"count": n}))
	return list


static func set_followers(n: int) -> String:
	TBw2Followers.set_count(n)
	return text("DEBUG_BW2_FOLLOWERS_DONE", {"count": n})


static func money_entries() -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	for step: int in MONEY_STEPS:
		list.append(with_status(TDebugMenu.make("DEBUG_BW2_MONEY_STEP", change_money.bind(step), {"step": "%+d" % step}), money_status))
	list.append(TDebugMenu.make("DEBUG_BW2_MONEY_ZERO", set_money.bind(0)))
	return list


static func change_money(step: int) -> String:
	var bag: TBag = TBag.current()
	return set_money(bag.money + step)


static func set_money(amount: int) -> String:
	TBag.current().set_money(maxi(0, amount))
	return money_status()


static func item_name(id: String) -> String:
	var item: TItem = TItems.item(StringName(id))
	return item.display_name() if item != null else id


## The entries for `ids`, split by first letter when there are many. `make_leaf(id)` builds the
## entry of one id.
static func letter_entries(ids: PackedStringArray, make_leaf: Callable) -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	if ids.size() <= LETTER_SPLIT:
		return leaf_entries(ids, make_leaf)
	var letters: PackedStringArray = PackedStringArray()
	for id: String in ids:
		var letter: String = id.substr(0, 1).to_upper()
		if not letters.has(letter):
			letters.append(letter)
	letters.sort()
	for letter: String in letters:
		list.append(menu_named(letter, letter_leaf_entries.bind(ids, letter, make_leaf)))
	return list


static func letter_leaf_entries(ids: PackedStringArray, letter: String, make_leaf: Callable) -> Array[TDebugMenu.Entry]:
	var chosen: PackedStringArray = PackedStringArray()
	for id: String in ids:
		if id.substr(0, 1).to_upper() == letter:
			chosen.append(id)
	return leaf_entries(chosen, make_leaf)


static func leaf_entries(ids: PackedStringArray, make_leaf: Callable) -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	for id: String in ids:
		list.append(make_leaf.call(id) as TDebugMenu.Entry)
	return list


static func species_leaf(id: String, action: Callable) -> TDebugMenu.Entry:
	var species: BattleSpecies = BattleDex.get_species(id)
	return TDebugMenu.make_named(species.name if species != null else id, action.bind(id))


static func move_leaf(id: String, index: int, slot: int) -> TDebugMenu.Entry:
	var move: BattleMove = BattleDex.get_move(id)
	return TDebugMenu.make_named(move.name if move != null else id, set_move.bind(id, index, slot))


static func held_leaf(id: String, index: int) -> TDebugMenu.Entry:
	return TDebugMenu.make_named(item_name(id), set_held.bind(id, index))


static func item_leaf(id: String) -> TDebugMenu.Entry:
	return menu_named(item_name(id), held_item_entries.bind(StringName(id)))


static func menu_keyed(title_key: String, entries_from: Callable) -> TDebugMenu.Entry:
	var entry: TDebugMenu.Entry = TDebugMenu.make(title_key, Callable())
	entry.entries_from = entries_from
	return entry


static func menu_named(title: String, entries_from: Callable) -> TDebugMenu.Entry:
	var entry: TDebugMenu.Entry = TDebugMenu.make_named(title, Callable())
	entry.entries_from = entries_from
	return entry


static func with_status(entry: TDebugMenu.Entry, status: Callable) -> TDebugMenu.Entry:
	entry.status = status
	return entry
