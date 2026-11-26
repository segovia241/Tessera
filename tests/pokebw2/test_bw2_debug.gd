extends TTest


func run() -> void:
	TGameBoot.ensure()
	TSave.new_game()
	TDebugMenu.ignore_debug_build = false
	check(TDebugMenu.available(), "the debug menu is available in a debug run")
	for id: StringName in [TBw2Debug.PARTY, TBw2Debug.BAG, TBw2Debug.MONEY, TBw2Debug.HEAL]:
		check(TDebugMenu.entry(id) != null, "registered: %s" % id)
	_test_party()
	_test_bag()
	await _test_screen()


func _children(entry: TDebugMenu.Entry) -> Array[TDebugMenu.Entry]:
	return entry.children()


func _find(list: Array[TDebugMenu.Entry], title: String) -> TDebugMenu.Entry:
	for entry: TDebugMenu.Entry in list:
		if entry.text() == title or entry.text().begins_with(title):
			return entry
	return null


func _test_party() -> void:
	var party: TParty = TParty.current()
	party.clear()
	TBw2Debug.add_species("pikachu")
	TBw2Debug.add_species("charizard")
	check_eq(party.size(), 2, "party: two Pokémon added")
	check_eq(party.at(0).species, "Pikachu", "party: added by dex id")
	check_eq(party.at(0).level, TBw2Debug.NEW_LEVEL, "party: at level 50")
	TBw2Debug.change_level(0, 10)
	check_eq(party.at(0).level, 60, "update: level up")
	TBw2Debug.set_level(0, 100)
	check_eq(party.at(0).level, 100, "update: level set")
	TBw2Debug.faint(0)
	check(party.at(0).is_fainted(), "update: fainted")
	TBw2Debug.heal(0)
	check(party.at(0).hp == party.at(0).max_hp(), "update: healed")
	TBw2Debug.set_status(1, "brn")
	check_eq(party.at(1).status, "brn", "update: status")
	TBw2Debug.toggle_shiny(1)
	check(party.at(1).shiny, "update: shiny")
	TBw2Debug.set_nature(1, "Modest")
	check_eq(party.at(1).nature, "Modest", "update: nature")
	TBw2Debug.set_held("leftovers", 1)
	check_eq(party.at(1).item, "leftovers", "update: held item")
	TBw2Debug.set_move("surf", 1, 0)
	check_eq(party.at(1).moves[0], "surf", "update: move replaced in its slot")
	TBw2Debug.set_ivs(1, 0)
	check_eq(party.at(1).ivs["spe"], 0, "update: IVs")
	TBw2Debug.change_species("blastoise", 1)
	check_eq(party.at(1).species, "Blastoise", "update: species")
	TBw2Debug.reorder(1, -1)
	check_eq(party.at(0).species, "Blastoise", "update: reorder")
	TBw2Debug.duplicate_member(0)
	check_eq(party.size(), 3, "create: duplicate")
	TBw2Debug.delete_member(2)
	check_eq(party.size(), 2, "delete: removed")
	var listed: Array[TDebugMenu.Entry] = _children(TDebugMenu.entry(TBw2Debug.PARTY))
	check(_find(listed, "1. Blastoise") != null and _find(listed, "2. Pikachu") != null, "read: the party list shows each member")
	var adder: TDebugMenu.Entry = _find(listed, TBw2Debug.text("DEBUG_BW2_ADD_POKEMON"))
	check(adder != null and adder.is_menu(), "create: an add menu")
	var letters: Array[TDebugMenu.Entry] = _children(adder)
	check(letters.size() > 10 and _find(letters, "P") != null, "create: species split by letter")
	var species: Array[TDebugMenu.Entry] = _children(_find(letters, "P"))
	check(_find(species, "Pikachu") != null, "create: Pikachu listed under P")
	for i: int in 4:
		TBw2Debug.add_species("eevee")
	check_eq(party.size(), 6, "create: up to six")
	check_eq(TBw2Debug.add_species("eevee"), TBw2Debug.text("DEBUG_BW2_PARTY_FULL"), "create: refuses a seventh")
	TBw2Debug.clear_party()
	check(party.is_empty(), "delete: empty the party")


func _test_bag() -> void:
	var bag: TBag = TBag.current()
	bag.clear()
	check(TItems.has(&"potion") and TItems.has(&"leftovers"), "items: the module's items are known")
	TBw2Debug.add_item(&"potion", 10)
	check_eq(bag.count(&"potion"), 10, "bag create: added")
	TBw2Debug.add_item(&"potion", 99)
	check_eq(bag.count(&"potion"), 109, "bag update: more")
	TBw2Debug.remove_item(&"potion", 9)
	check_eq(bag.count(&"potion"), 100, "bag update: fewer")
	TBw2Debug.remove_all(&"potion")
	check_eq(bag.count(&"potion"), 0, "bag delete: all removed")
	var pockets: Array[TDebugMenu.Entry] = _children(TDebugMenu.entry(TBw2Debug.BAG))
	check(pockets.size() >= 5, "bag read: one entry per pocket (%d)" % pockets.size())
	TBw2Debug.add_item(&"oranberry", 3)
	var berries: TDebugMenu.Entry = _find(pockets, TBw2Debug.text("BW2BAG_POCKET_BERRIES"))
	check(berries != null, "bag read: the berries pocket")
	if berries != null:
		var inside: Array[TDebugMenu.Entry] = _children(berries)
		check(_find(inside, TBw2Debug.item_name("oranberry")) != null, "bag read: the pocket lists what it holds")
		var adder: TDebugMenu.Entry = _find(inside, TBw2Debug.text("DEBUG_BW2_ADD_ITEM"))
		check(adder != null and not _children(adder).is_empty(), "bag create: the pocket's items can be added")
	TBw2Debug.set_money(0)
	TBw2Debug.change_money(1000)
	check_eq(bag.money, 1000, "money: changed")
	TBw2Debug.change_money(-5000)
	check_eq(bag.money, 0, "money: never below 0")
	TBw2Debug.clear_bag()
	check(bag.is_empty(), "bag delete: empty the bag")


func _test_screen() -> void:
	TBw2Debug.add_species("pikachu")
	var screen: TGameScreen = TDebugMenu.open(self)
	check(screen != null, "screen: the debug menu opens")
	await process_frame
	var debug: TDebugScreen = screen as TDebugScreen
	var party_row: TDebugEntryRow = debug.row_of(TBw2Debug.PARTY)
	check(party_row != null, "screen: the party entry is listed")
	debug.run(party_row.entry)
	await process_frame
	var sub: TDebugScreen = TGameScreens.top() as TDebugScreen
	check(sub != null and sub != debug, "screen: the party submenu opens")
	var first: TDebugMenu.Entry = sub.entry_rows[0].entry
	sub.run(first)
	await process_frame
	var member_menu: TDebugScreen = TGameScreens.top() as TDebugScreen
	var delete_row: TDebugEntryRow = null
	for row: TDebugEntryRow in member_menu.entry_rows:
		if row.entry.text() == TBw2Debug.text("DEBUG_BW2_DELETE"):
			delete_row = row
	check(delete_row != null, "screen: a member has a delete entry")
	if delete_row != null:
		member_menu.run(delete_row.entry)
		await process_frame
		await process_frame
		check(TParty.current().is_empty(), "screen: delete removes the Pokémon")
		check(TGameScreens.top() == sub, "screen: back on the party list")
		check(_find(sub.menu.children(), "1.") == null, "screen: the party list is rebuilt without it")
	TGameScreens.close_all()
	await process_frame
