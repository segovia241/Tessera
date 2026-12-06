class_name TBw2DexNavScreen
extends TGameScreen
## The DexNav (screen id `dexnav`), after Omega Ruby / Alpha Sapphire's: the Pokémon of the place the
## player stands in, from its encounter table (`TBw2Encounters.table_for`), in two levels:
## - the sections: one `section_scene` per kind of encounter the place has (grass, dark grass,
##   shaking grass, Surf, rippling water, fishing, rippling fishing, the three rods of other games),
##   only the kinds with species, with how many of them the Pokédex has seen; the section under the
##   cursor shows its species in the list and its counts in `summary_part`. Left and right move, A
##   enters, B closes.
## - inside a section: its species as a list of `row_scene` (the Pokédex's rows: a caught one in its
##   colours, a seen one as a silhouette, one never seen without icon or name), and the selected one's
##   search level, chain and what a Pokémon found now may have (`TBw2DexNav.chances`). Up and down
##   move, A searches a seen species, B goes back to the sections. Each section keeps its cursor
##   while the screen is open.
## Searching closes the screen with {"species": name, "kind": the section's kind} and, with
## `start_search`, every screen over the map, and starts the search on the map (`TBw2DexNavSearch`,
## its HUD made from `hud_scene`).
## On a cave map (`TBw2MapProperties.environment`) the grass section, which holds the cave floor's
## Pokémon, is named with `cave_key`.
## By touch: a section enters it, a row selects it (again: searches), `search_button` searches,
## `back_button` goes back or closes. The design is the scene's; the script fills the nodes it is
## given and skips the ones left empty.

@export_group("Sections")
## Where the sections go; what it holds in the scene (samples) is replaced when the screen opens.
@export var sections: Container
@export var section_scene: PackedScene
## The name of each kind of encounter.
@export var section_keys: Dictionary[StringName, String] = {
	TBw2EncounterTable.GRASS: "BW2_DEXNAV_GRASS", TBw2EncounterTable.DARK_GRASS: "BW2_DEXNAV_DARK_GRASS",
	TBw2EncounterTable.SHAKING_GRASS: "BW2_DEXNAV_SHAKING_GRASS", TBw2EncounterTable.SURF: "BW2_DEXNAV_WATER",
	TBw2EncounterTable.RIPPLING_SURF: "BW2_DEXNAV_RIPPLING_WATER", TBw2EncounterTable.FISHING: "BW2_DEXNAV_FISHING",
	TBw2EncounterTable.RIPPLING_FISHING: "BW2_DEXNAV_RIPPLING_FISHING", TBw2EncounterTable.OLD_ROD: "BW2_DEXNAV_OLD_ROD",
	TBw2EncounterTable.GOOD_ROD: "BW2_DEXNAV_GOOD_ROD", TBw2EncounterTable.SUPER_ROD: "BW2_DEXNAV_SUPER_ROD",
}
## The grass section's name on a cave map.
@export var cave_key: String = "BW2_DEXNAV_CAVE"
## "{seen} / {total}" on each section.
@export var section_count_key: String = "BW2_DEXNAV_SECTION_COUNT"
## Shown while choosing a section (its name and counts) and while inside one (the selected species).
@export var summary_part: CanvasItem
@export var summary_name_label: Label
@export var summary_seen_label: Label
@export var summary_seen_key: String = "BW2_DEXNAV_SUMMARY_SEEN"
@export var summary_caught_label: Label
@export var summary_caught_key: String = "BW2_DEXNAV_SUMMARY_CAUGHT"
@export var selected_part: CanvasItem
## The footer's hints of each level.
@export var sections_hints: CanvasItem
@export var list_hints: CanvasItem
@export_group("List")
@export var rows: Container
@export var row_scene: PackedScene
@export var visible_rows: int = 6
@export var more_above: CanvasItem
@export var more_below: CanvasItem
@export_group("")
@export var place_label: Label
## Shown when the place has no wild Pokémon.
@export var empty_label: Label
@export var back_button: BaseButton
@export var search_button: BaseButton
@export_group("Selected")
@export var picture: TPokemonPicture
@export var name_label: Label
@export var level_label: Label
@export var level_key: String = "BW2_DEXNAV_LEVEL"
@export var chain_label: Label
@export var chain_key: String = "BW2_DEXNAV_CHAIN"
@export var hidden_ability_label: Label
@export var egg_move_label: Label
@export var percent_key: String = "BW2_DEXNAV_PERCENT"
@export var ivs_label: Label
@export var ivs_key: String = "BW2_DEXNAV_IVS"
## Shown for a species never seen (with its "?" picture), and for a seen one (its data and the search
## button).
@export var unknown_part: CanvasItem
@export var known_part: CanvasItem
## How far `selected_part` moves while it shows a species never seen (its smaller panel centred).
@export var unknown_offset: Vector2 = Vector2.ZERO
@export_group("Search")
## Whether choosing a species starts its search on the map (off: the screen only closes with it).
@export var start_search: bool = true
## The HUD left on the map during the search (a `TBw2DexNavHud`).
@export var hud_scene: PackedScene
@export_group("Sounds")
@export var move_sound: AudioStream
@export_group("")

## Every kind a section may show, in this order.
const SECTION_KINDS: Array[StringName] = [TBw2EncounterTable.GRASS, TBw2EncounterTable.DARK_GRASS,
		TBw2EncounterTable.SHAKING_GRASS, TBw2EncounterTable.SURF, TBw2EncounterTable.RIPPLING_SURF,
		TBw2EncounterTable.FISHING, TBw2EncounterTable.RIPPLING_FISHING, TBw2EncounterTable.OLD_ROD,
		TBw2EncounterTable.GOOD_ROD, TBw2EncounterTable.SUPER_ROD]

var table: TBw2EncounterTable = null
var section_nodes: Array[TBw2DexNavSection] = []
var section: int = 0
## Inside a section (its list) or choosing one.
var entered: bool = false
## The current section's species: {num, id (the species' name), name}.
var species: Array[Dictionary] = []
var selected: int = 0
var first: int = 0
var row_nodes: Array[TBw2DexRow] = []
## The map the screen was opened on, and whether it is a cave.
var map: TesseraMap = null
var is_cave: bool = false
## The search started on closing, if any.
var search_started: TBw2DexNavSearch = null
## Each section's cursor (selected, first) by kind, kept while the screen is open.
var cursors: Dictionary[StringName, Vector2i] = {}
var _player: AudioStreamPlayer = null
var _selected_home: Vector2 = Vector2.ZERO


func _opened() -> void:
	if back_button != null and not back_button.pressed.is_connected(back):
		back_button.pressed.connect(back)
	if search_button != null and not search_button.pressed.is_connected(search):
		search_button.pressed.connect(search)
	if selected_part is Control:
		_selected_home = (selected_part as Control).position
	elif selected_part is Node2D:
		_selected_home = (selected_part as Node2D).position
	map = args.get("map") as TesseraMap
	if map == null:
		map = get_tree().current_scene as TesseraMap
	var props: TBw2MapProperties = TBw2MapProperties.of(map) if map != null else null
	is_cave = bool(args.get("cave", props != null and props.environment() == TBw2MapProperties.BattleEnvironment.CAVE))
	var found: TBw2EncounterTable = args.get("table") as TBw2EncounterTable
	if found == null and map != null:
		found = TBw2Encounters.table_for(map)
	var place: String = str(args.get("place", ""))
	if place.is_empty() and map != null:
		place = TBw2Nuzlocke.area_of(map)
	_build_rows()
	show_table(found, tr(place))


## Makes one section per kind of `p_table` with species and shows the first, not entered.
func show_table(p_table: TBw2EncounterTable, place: String) -> void:
	table = p_table
	if place_label != null:
		place_label.text = place
	section_nodes.clear()
	if sections != null:
		for child: Node in sections.get_children():
			sections.remove_child(child)
			child.queue_free()
	var dex: TBw2Pokedex = TBw2Pokedex.shared()
	for kind: StringName in SECTION_KINDS:
		var names: PackedStringArray = species_of(table, [kind])
		if names.is_empty() or sections == null or section_scene == null:
			continue
		var node: TBw2DexNavSection = section_scene.instantiate() as TBw2DexNavSection
		if node == null:
			continue
		node.kind = kind
		sections.add_child(node)
		node.show_section(tr(section_name_key(kind)))
		var seen: int = 0
		for species_name: String in names:
			if dex.is_seen(species_name):
				seen += 1
		node.show_count(tr(section_count_key).format({"seen": seen, "total": names.size()}))
		node.chosen.connect(_on_section_chosen)
		section_nodes.append(node)
	if empty_label != null:
		empty_label.visible = section_nodes.is_empty()
	entered = false
	species.clear()
	cursors.clear()
	section = 0
	select_section(0)


## The text key naming the section of `kind`: `cave_key` for the grass of a cave.
func section_name_key(kind: StringName) -> String:
	if kind == TBw2EncounterTable.GRASS and is_cave and not cave_key.is_empty():
		return cave_key
	return section_keys.get(kind, String(kind))


## The species of `kinds` in `p_table`, each once, in slot order.
static func species_of(p_table: TBw2EncounterTable, kinds: Array) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	if p_table == null:
		return names
	for kind: StringName in kinds:
		for slot: TBw2EncounterSlot in p_table.slots(kind):
			if slot != null and not slot.species.is_empty() and not names.has(slot.species):
				names.append(slot.species)
	return names


## The National number and name of `species_name` for a row ({num, id, name}); a form shows its base
## species' number and its own name.
static func row_item(species_name: String) -> Dictionary:
	var key: String = TBw2Pokedex.key_of(species_name)
	for item: Dictionary in TBw2DexList.national():
		if str(item.get("id", "")) == key:
			var entry: BattleSpecies = BattleDex.get_species(species_name)
			return {"num": int(item.get("num", 0)), "id": species_name, "name": entry.name if entry != null else str(item.get("name", ""))}
	return {"num": 0, "id": species_name, "name": species_name}


func _action(action_name: StringName) -> bool:
	if not entered:
		match action_name:
			&"move_left":
				_move_section(-1)
				return true
			&"move_right":
				_move_section(1)
				return true
			&"interact":
				enter()
				return true
		return super._action(action_name)
	match action_name:
		&"move_up":
			move(-1)
			return true
		&"move_down":
			move(1)
			return true
		&"interact":
			search()
			return true
		&"cancel":
			back()
			return true
	return super._action(action_name)


## Shows the section at `index`: its species in the list, its counts, its cursor where it was left.
func select_section(index: int) -> void:
	if section < section_nodes.size() and not species.is_empty():
		cursors[section_nodes[section].kind] = Vector2i(selected, first)
	section = clampi(index, 0, maxi(0, section_nodes.size() - 1))
	for i: int in section_nodes.size():
		section_nodes[i].set_selected(i == section)
	species.clear()
	var kind: StringName = section_nodes[section].kind if section < section_nodes.size() else &""
	if kind != &"":
		for species_name: String in species_of(table, [kind]):
			species.append(row_item(species_name))
	var cursor: Vector2i = cursors.get(kind, Vector2i.ZERO)
	selected = cursor.x
	first = cursor.y
	_fill_summary(kind)
	_show_level()


## Moves the cursor into the current section's list.
func enter() -> void:
	if species.is_empty():
		return
	entered = true
	_play(move_sound)
	_show_level()


## Inside a section, back to the sections; else closes.
func back() -> void:
	if entered:
		entered = false
		_show_level()
		return
	close()


func move(step: int) -> void:
	var before: int = selected
	select(selected + step)
	if selected != before:
		_play(move_sound)


func select(index: int) -> void:
	selected = clampi(index, 0, maxi(0, species.size() - 1))
	if selected < first:
		first = selected
	elif selected >= first + row_nodes.size():
		first = selected - row_nodes.size() + 1
	first = clampi(first, 0, maxi(0, species.size() - row_nodes.size()))
	_fill_rows()
	_fill_selected()


## Closes with the selected species to search, when the Pokédex has seen it.
func search() -> void:
	if not entered or selected >= species.size():
		return
	var species_name: String = str(species[selected].get("id", ""))
	if not TBw2Pokedex.shared().is_seen(species_name):
		return
	var kind: StringName = section_nodes[section].kind if section < section_nodes.size() else &""
	close({"species": species_name, "kind": kind})
	if not start_search or map == null:
		return
	TGameScreens.close_all()
	search_started = TBw2DexNavSearch.begin(map, species_name, kind, hud_scene)


func _move_section(step: int) -> void:
	if section_nodes.size() < 2:
		return
	select_section(wrapi(section + step, 0, section_nodes.size()))
	_play(move_sound)


func _show_level() -> void:
	if summary_part != null:
		summary_part.visible = not entered and not section_nodes.is_empty()
	if selected_part != null:
		selected_part.visible = entered
	if sections_hints != null:
		sections_hints.visible = not entered
	if list_hints != null:
		list_hints.visible = entered
	select(selected)


func _fill_summary(kind: StringName) -> void:
	var dex: TBw2Pokedex = TBw2Pokedex.shared()
	var seen: int = 0
	var caught: int = 0
	for item: Dictionary in species:
		var species_name: String = str(item.get("id", ""))
		if dex.is_seen(species_name):
			seen += 1
		if dex.is_caught(species_name):
			caught += 1
	if summary_name_label != null:
		summary_name_label.text = tr(section_name_key(kind)) if kind != &"" else ""
	if summary_seen_label != null:
		summary_seen_label.text = tr(summary_seen_key).format({"count": seen, "total": species.size()})
	if summary_caught_label != null:
		summary_caught_label.text = tr(summary_caught_key).format({"count": caught, "total": species.size()})


func _build_rows() -> void:
	row_nodes.clear()
	if rows == null:
		return
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	if row_scene == null:
		return
	for i: int in visible_rows:
		var row: TBw2DexRow = row_scene.instantiate() as TBw2DexRow
		if row != null:
			rows.add_child(row)
			row.chosen.connect(_on_row_chosen)
			row_nodes.append(row)


func _fill_rows() -> void:
	var dex: TBw2Pokedex = TBw2Pokedex.shared()
	for i: int in row_nodes.size():
		var index: int = first + i
		var row: TBw2DexRow = row_nodes[i]
		row.visible = index < species.size()
		if not row.visible:
			continue
		var item: Dictionary = species[index]
		row.show_species(item, TBw2DexList.state_of(dex, str(item.get("id", ""))))
		row.set_selected(entered and index == selected)
	if more_above != null:
		more_above.visible = first > 0
	if more_below != null:
		more_below.visible = first + row_nodes.size() < species.size()


func _fill_selected() -> void:
	var has_one: bool = entered and selected < species.size()
	var species_name: String = str(species[selected].get("id", "")) if has_one else ""
	var known: bool = has_one and TBw2Pokedex.shared().is_seen(species_name)
	if unknown_part != null:
		unknown_part.visible = has_one and not known
	var shift: Vector2 = unknown_offset if has_one and not known else Vector2.ZERO
	if selected_part is Control:
		(selected_part as Control).position = _selected_home + shift
	elif selected_part is Node2D:
		(selected_part as Node2D).position = _selected_home + shift
	if known_part != null:
		known_part.visible = known
	if search_button != null:
		search_button.visible = known
	if picture != null:
		picture.visible = known
		if known:
			picture.show_species(species_name)
		else:
			picture.clear()
	if not has_one:
		return
	var record: TBw2DexNav = TBw2DexNav.shared()
	if name_label != null:
		name_label.text = str(species[selected].get("name", "")) if known else tr(&"BW2_DEX_UNKNOWN_NAME")
	var chances: Dictionary = record.chances(species_name)
	if level_label != null:
		level_label.text = tr(level_key).format({"level": record.search_level(species_name)})
	if chain_label != null:
		chain_label.text = tr(chain_key).format({"chain": record.chain_of(species_name)})
	if hidden_ability_label != null:
		hidden_ability_label.text = tr(percent_key).format({"value": chances.get("hidden_ability", 0)})
	if egg_move_label != null:
		egg_move_label.text = tr(percent_key).format({"value": chances.get("egg_move", 0)})
	if ivs_label != null:
		ivs_label.text = tr(ivs_key).format({"count": chances.get("perfect_ivs", 0)})


func _on_section_chosen(node: TBw2DexNavSection) -> void:
	var index: int = section_nodes.find(node)
	if index != section or entered:
		entered = false
		select_section(index)
	enter()


func _on_row_chosen(row: TBw2DexRow) -> void:
	var index: int = first + row_nodes.find(row)
	if not entered:
		entered = true
		_show_level()
	if index == selected:
		search()
		return
	select(index)
	_play(move_sound)


func _play(stream: AudioStream) -> void:
	if stream == null:
		return
	if _player == null:
		_player = AudioStreamPlayer.new()
		_player.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
		add_child(_player)
	_player.stream = stream
	_player.play()
