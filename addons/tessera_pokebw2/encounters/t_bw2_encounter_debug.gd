class_name TBw2EncounterDebug
extends RefCounted
## The debug menu's "Wild encounters" (`TBw2Debug`): start one now, turn them on and off (the game
## flag `FLAG_NO_ENCOUNTERS`), and the current map's table with the chance of every slot.

const ENTRY: StringName = &"pokebw2.encounters"
const ORDER: int = 260
const KIND_KEYS: Dictionary[StringName, String] = {
	TBw2EncounterTable.GRASS: "DEBUG_BW2_ENC_GRASS",
	TBw2EncounterTable.DARK_GRASS: "DEBUG_BW2_ENC_DARK_GRASS",
	TBw2EncounterTable.SHAKING_GRASS: "DEBUG_BW2_ENC_SHAKING_GRASS",
	TBw2EncounterTable.SURF: "DEBUG_BW2_ENC_SURF",
	TBw2EncounterTable.RIPPLING_SURF: "DEBUG_BW2_ENC_RIPPLING_SURF",
	TBw2EncounterTable.FISHING: "DEBUG_BW2_ENC_FISHING",
	TBw2EncounterTable.RIPPLING_FISHING: "DEBUG_BW2_ENC_RIPPLING_FISHING",
	TBw2EncounterTable.OLD_ROD: "DEBUG_BW2_ENC_OLD_ROD",
	TBw2EncounterTable.GOOD_ROD: "DEBUG_BW2_ENC_GOOD_ROD",
	TBw2EncounterTable.SUPER_ROD: "DEBUG_BW2_ENC_SUPER_ROD",
}


static func register() -> void:
	var entry: TDebugMenu.Entry = TDebugMenu.register_menu(ENTRY, "DEBUG_BW2_ENCOUNTERS", TBw2Debug.SECTION, entries, ORDER)
	entry.status = status


static func text(key: String, values: Dictionary = {}) -> String:
	return String(TranslationServer.translate(StringName(key))).format(values)


static func status() -> String:
	return TDebugBuiltin.on_off(not TBw2Flags.no_encounters())


static func entries() -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	list.append(TDebugMenu.make("DEBUG_BW2_ENC_NOW", start_now))
	var toggle: TDebugMenu.Entry = TDebugMenu.make("DEBUG_BW2_ENC_SWITCH", toggle_encounters)
	toggle.status = status
	list.append(toggle)
	var table_entry: TDebugMenu.Entry = TDebugMenu.make("DEBUG_BW2_ENC_TABLE", Callable())
	table_entry.entries_from = table_entries
	table_entry.status = table_status
	list.append(table_entry)
	var rate: TDebugMenu.Entry = TDebugMenu.make("DEBUG_BW2_ENC_RATE", Callable())
	rate.status = rate_status
	list.append(rate)
	return list


## Starts a wild battle on the current map at once and closes the menu.
static func start_now() -> String:
	var map: TesseraMap = TDebugBuiltin.current_map()
	if map == null:
		return text("DEBUG_BW2_SAMPLE_NEEDS_MAP")
	if TBw2Encounters.table_for(map) == null:
		return text("DEBUG_BW2_ENC_NO_TABLE")
	if TParty.current().able_count() == 0:
		return text("DEBUG_BW2_ENC_NO_PARTY")
	TGameScreens.close_all()
	if not TBw2Encounters.force(map):
		return text("DEBUG_BW2_ENC_NONE")
	return ""


static func toggle_encounters() -> String:
	var off: bool = not TBw2Flags.no_encounters()
	TGameFlags.set_value(TBw2Flags.NO_ENCOUNTERS, off)
	return text("DEBUG_BW2_ENC_OFF") if off else text("DEBUG_BW2_ENC_ON")


static func table_status() -> String:
	var map: TesseraMap = TDebugBuiltin.current_map()
	var id: StringName = TBw2Encounters.table_id(map)
	if id == &"" or TBw2Encounters.table(id) == null:
		return "-"
	return String(id)


static func rate_status() -> String:
	return text("DEBUG_BW2_ENC_RATE_STATUS", {"rate": TBw2Encounters.state.rate, "steps": TBw2Encounters.state.step_counter})


## One section per kind of the table, a row per slot: species, levels and its chance.
static func table_entries() -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	var map: TesseraMap = TDebugBuiltin.current_map()
	var table: TBw2EncounterTable = TBw2Encounters.table_for(map)
	if table == null:
		list.append(TDebugMenu.make("DEBUG_BW2_ENC_NO_TABLE", Callable()))
		return list
	for kind: StringName in TBw2EncounterTable.KINDS + TBw2EncounterTable.EXTRA_KINDS:
		if not table.has_kind(kind):
			continue
		var heading: String = section_title(table, kind)
		var odds: PackedInt32Array = TBw2EncounterTable.odds(kind)
		var slots: Array[TBw2EncounterSlot] = table.full_slots(kind)
		for i: int in slots.size():
			var slot: TBw2EncounterSlot = slots[i]
			var row: TDebugMenu.Entry = TDebugMenu.make_named(slot_title(slot), Callable())
			row.section = heading
			row.status = percent.bind(odds[i] if i < odds.size() else 0)
			list.append(row)
	return list


static func section_title(table: TBw2EncounterTable, kind: StringName) -> String:
	var name: String = text(KIND_KEYS.get(kind, String(kind)))
	if kind in TBw2EncounterTable.EXTRA_KINDS:
		return name
	if kind == TBw2EncounterTable.FISHING or kind == TBw2EncounterTable.RIPPLING_FISHING or kind == TBw2EncounterTable.SHAKING_GRASS or kind == TBw2EncounterTable.RIPPLING_SURF:
		return text("DEBUG_BW2_ENC_SECTION", {"kind": name, "rate": table.rate(kind)})
	var config: PackedInt32Array = TBw2EncounterTable.rate_config(table.rate(kind))
	return text("DEBUG_BW2_ENC_SECTION_CLIMB", {"kind": name, "rate": table.rate(kind), "max": config[2], "steps": config[3]})


static func slot_title(slot: TBw2EncounterSlot) -> String:
	if slot.is_empty():
		return "-"
	return text("DEBUG_BW2_ENC_SLOT", {"species": slot.species, "level": slot.level_text()})


static func percent(value: int) -> String:
	return "%d %%" % value
