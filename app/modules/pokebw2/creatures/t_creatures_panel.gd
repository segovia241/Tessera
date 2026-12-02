class_name TCreaturesPanel
extends HBoxContainer
## The editor's Creatures module: the project's species (left: searched by name or number, with
## their icons) and the chosen one's sheet. Its header shows the species and whether the project
## changes it, with Restore original, and a form picker when the species has forms (Zoroark and
## Zoroark of Hisui, the Megas...: every page then shows the chosen form); then six pages.
## - Battle: types, base stats (bars, Tessera's value beside a changed one, the total), abilities
##   (first, second, hidden), B2W2's catch rate, base experience, growth and EV yield, gender,
##   height, weight and egg groups.
## - Moves: by level (level and move), TMs, egg moves and tutor moves.
## - Evolution: what it evolves from, and each species it evolves into, with how (level, friendship,
##   held item, known move, item, trade), when (any time, day, night) and where (any region, or only
##   in a region that evolves Alola's, Galar's... forms: `evo_region`, `TBw2Evolution`). How a species evolves is
##   kept on the evolved one, as the Dex does.
## - Mega: the species' Mega Evolutions, each with the stone it Mega Evolves with (Tessera's and the
##   project's own; Add Mega makes a Mega form starting from the species' data); on a Mega form, its
##   stone and its species.
## - Fusion: the Pokémon the species fuses with out of battle (`TBw2Fusion`: partner, item, the form it
##   becomes and the moves that change); on a fused form, what it is the fusion of.
## - Pokédex: the form's entry (category and text in one of the game's languages, `TLanguageSelect`;
##   height, weight, color, shape), written to the project's `data/pokedex/entries.json` as it changes.
## - On the map: how it moves, behaves and sleeps out on the map (`TBw2WildProfile`), Auto taking what
##   its data gives, written to `data/overworld_profiles.json`.
## - Graphics: the species graphics editor for this species and its forms (`TSpeciesGraphicsScreen`
##   embedded: sprites, icon, overworld sprite, cry, Pokédex entry, on the map), made the first time
##   the page opens and kept; its changes wait for its Save, and are saved when the module closes.
## The list's image button shows instead the sprites each species and form still lacks
## (`TSpriteReport`); choosing one opens its Graphics page.
## Every change is written at once to the project's `data/species/<id>.json` (`TSpeciesFiles`);
## Tessera's own data is only read.

## A species' data changed (written).
signal changed(species_name: String)

const LIST_WIDTH: float = 280.0
const ICON: int = 32
const STAT_MAX: int = 255
const PAGES: PackedStringArray = ["APP_CREATURES_PAGE_BATTLE", "APP_CREATURES_PAGE_MOVES", "APP_CREATURES_PAGE_EVOLUTION",
	"APP_CREATURES_PAGE_MEGA", "APP_CREATURES_PAGE_FUSION", "APP_SPECIES_ART_PAGE_DEX", "APP_SPECIES_ART_PAGE_MAP", "APP_CREATURES_PAGE_GRAPHICS"]
const PAGE_BATTLE: int = 0
const PAGE_MOVES: int = 1
const PAGE_EVOLUTION: int = 2
const PAGE_MEGA: int = 3
const PAGE_FUSION: int = 4
const PAGE_DEX: int = 5
const PAGE_MAP: int = 6
const PAGE_GRAPHICS: int = 7
## How a species evolves (`evo_type`, "" by level) and its text; others the Dex has (`levelExtra`,
## `other`) are shown as Other and kept.
const EVO_METHODS: Array[Array] = [["", "APP_CREATURES_EVO_LEVEL"], ["levelFriendship", "APP_CREATURES_EVO_FRIENDSHIP"],
	["levelHold", "APP_CREATURES_EVO_HOLD"], ["levelMove", "APP_CREATURES_EVO_MOVE"], ["useItem", "APP_CREATURES_EVO_ITEM"],
	["trade", "APP_CREATURES_EVO_TRADE"], ["other", "APP_CREATURES_EVO_OTHER"]]
## When it evolves (`evo_condition`, as the Dex writes it; `TBw2Evolution` reads day and night).
const EVO_TIMES: Array[Array] = [["", "APP_CREATURES_EVO_ANY_TIME"], ["during the day", "APP_CREATURES_EVO_DAY"],
	["at night", "APP_CREATURES_EVO_NIGHT"]]
const DEFAULT_EVO_LEVEL: int = 16
## How a species evolves, kept on it (removing an evolution the project added brings them back).
const EVOLUTION_KEYS: PackedStringArray = ["prevo", "evo_type", "evo_level", "evo_item", "evo_move", "evo_condition", "evo_region"]
const GENDER_MODES: PackedStringArray = ["APP_CREATURES_GENDER_RATIO", "APP_CREATURES_GENDER_MALE", "APP_CREATURES_GENDER_FEMALE", "APP_CREATURES_GENDER_NONE"]

static var _ability_names: Dictionary[String, String] = {}
static var _ability_ids: Dictionary[String, String] = {}

var project_dir: String = ""
var species_name: String = ""
## The page shown (`PAGE_BATTLE`, `PAGE_MOVES`, `PAGE_EVOLUTION`, `PAGE_MEGA`, `PAGE_FUSION`,
## `PAGE_GRAPHICS`), kept when another species is chosen.
var page: int = PAGE_BATTLE
var list: ItemList = null
var search: LineEdit = null
var _listed: PackedStringArray = PackedStringArray()
var _index: Array = []
var _sheet: VBoxContainer = null
var _top: VBoxContainer = null
var _scroll: ScrollContainer = null
## The Graphics page, made the first time it is shown.
var graphics: TSpeciesGraphicsScreen = null
## The missing sprites report, made the first time it is shown.
var report: TSpriteReport = null
## The sheet's parts PokéAPI's button brings, each with the fields it writes (the move lists and the
## Pokédex entry are written their own way: `sync_section`).
const API_SECTIONS: Dictionary[String, PackedStringArray] = {
	"types": ["types"], "stats": ["base_stats"], "abilities": ["abilities"],
	"training": ["catch_rate", "base_exp", "growth", "ev_yield"],
	"breeding": ["gender", "gender_ratio", "height_m", "weight_kg", "egg_groups"],
	"levelup": [], "tm": [], "egg": [], "tutor": [], "dex": [],
}

## The Pokédex page's fields (null when another page is shown).
var dex_language: TLanguageSelect = null
var dex_category: LineEdit = null
var dex_text: TextEdit = null
var dex_height: SpinBox = null
var dex_weight: SpinBox = null
var dex_color: OptionButton = null
var dex_shape: OptionButton = null
## The language the Pokédex page's category and text are in.
var dex_shown_language: String = ""
## The On the map page's pickers: locomotion, behavior, sleeps.
var map_pickers: Array[OptionButton] = []
var _picker: TSpeciesPicker = null
var _icons: Dictionary[String, Texture2D] = {}


func _init(p_project_dir: String = "") -> void:
	project_dir = p_project_dir
	add_theme_constant_override("separation", TTokens.SPACE_M)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_index = TSpeciesArt.species_index(project_dir)
	add_child(_list_card())
	var right: VBoxContainer = TUi.vbox(TTokens.SPACE_M)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(right)
	_top = TUi.vbox(TTokens.SPACE_M)
	right.add_child(_top)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_scroll)
	_sheet = TUi.vbox(TTokens.SPACE_M)
	_sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_sheet)
	refresh_list()
	show_species(str((_index[0] as Dictionary).get("name", "")) if not _index.is_empty() else "")


## Lists the species whose name or number holds the search text; a changed one is marked.
func refresh_list() -> void:
	list.clear()
	_listed = PackedStringArray()
	var needle: String = search.text.strip_edges().to_lower()
	for entry: Variant in _index:
		var shown: String = str((entry as Dictionary).get("name", ""))
		var num: int = int((entry as Dictionary).get("num", 0))
		if not needle.is_empty() and not shown.to_lower().contains(needle) and not str(num).begins_with(needle):
			continue
		_listed.append(shown)
		list.add_item(_item_text(shown, num), _icon(shown))
		if shown == species_name:
			list.select(list.item_count - 1)
	_load_icons.call_deferred()


## Shows a species' sheet ("" for none).
func show_species(name_shown: String) -> void:
	species_name = name_shown
	var base: String = base_of(name_shown)
	for i: int in _listed.size():
		if _listed[i] == base:
			list.select(i)
			_scroll_to_selected.call_deferred()
	_build_sheet()


## The forms of the species `name_shown` is (or is a form of), as the index lists them: {name, forme,
## gender} each, the species itself first; one entry when it has no other.
func forms_of(name_shown: String) -> Array:
	for entry: Variant in _index:
		for form: Variant in (entry as Dictionary).get("forms", []):
			if str((form as Dictionary).get("name", "")) == name_shown:
				return (entry as Dictionary).get("forms", []) as Array
	return [{"name": name_shown, "forme": "", "gender": ""}]


## The species of the list that `name_shown` is a form of (itself for a species).
func base_of(name_shown: String) -> String:
	for entry: Variant in _index:
		for form: Variant in (entry as Dictionary).get("forms", []):
			if str((form as Dictionary).get("name", "")) == name_shown:
				return str((entry as Dictionary).get("name", name_shown))
	return name_shown


## Sets one field the project changes on the shown species and writes it.
func set_field(key: String, value: Variant) -> void:
	if species_name.is_empty():
		return
	TSpeciesFiles.set_field(project_dir, species_name, key, value)
	_mark_listed(species_name)
	changed.emit(species_name)


## Brings every field of the species back to Tessera's values.
func restore_original() -> void:
	TSpeciesFiles.restore(project_dir, species_name, TSpeciesFiles.FIELDS)
	_mark_listed(species_name)
	changed.emit(species_name)
	_build_sheet()


func _list_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(_mark(&"pokeball"))
	var title: Label = TUi.label("APP_CREATURES_TAB", TTokens.CARD_TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var add: Button = TUi.button("APP_CREATURES_NEW", TTokens.SECONDARY_BUTTON, &"plus")
	add.pressed.connect(ask_new_species)
	head.add_child(add)
	var missing: TIconButton = TIconButton.new()
	missing.name = "SpriteReportButton"
	missing.icon_name = &"image"
	missing.tooltip_text = "APP_SPRITES_TITLE"
	missing.pressed.connect(show_sprite_report)
	head.add_child(missing)
	box.add_child(head)
	search = LineEdit.new()
	search.placeholder_text = "APP_CREATURES_SEARCH"
	search.right_icon = TIcons.texture(&"search", 16)
	search.clear_button_enabled = true
	search.text_changed.connect(func(_t: String) -> void: refresh_list())
	box.add_child(search)
	list = ItemList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.fixed_icon_size = Vector2i(ICON, ICON)
	list.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	list.item_selected.connect(func(i: int) -> void: show_species(_listed[i]))
	box.add_child(list)
	var card: PanelContainer = _card(box)
	card.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	return card


func _build_sheet() -> void:
	for holder: Container in [_top, _sheet]:
		for child: Node in holder.get_children():
			holder.remove_child(child)
			child.queue_free()
	_scroll.visible = true
	_top.visible = true
	if graphics != null:
		graphics.visible = false
	if report != null:
		report.visible = false
	if species_name.is_empty() or (TSpeciesFiles.original(species_name) == null and not TSpeciesFiles.is_new(project_dir, species_name)):
		var empty: TEmptyState = TEmptyState.new()
		empty.icon_name = &"pokeball"
		empty.title = "APP_CREATURES_EMPTY_TITLE"
		empty.message = "APP_CREATURES_EMPTY_MESSAGE"
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_sheet.add_child(empty)
		return
	_top.add_child(_header())
	var tabs: TabBar = TabBar.new()
	for key: String in PAGES:
		tabs.add_tab(key)
	tabs.current_tab = page
	tabs.tab_changed.connect(show_page)
	_top.add_child(tabs)
	match page:
		PAGE_GRAPHICS:
			_show_graphics()
		PAGE_DEX:
			_build_dex()
		PAGE_MAP:
			_build_map()
		PAGE_MEGA:
			_build_mega()
		PAGE_FUSION:
			_build_fusion()
		PAGE_MOVES:
			_build_moves()
		PAGE_EVOLUTION:
			_build_evolution()
		_:
			_build_battle()


## Makes a Mega form of the shown species (`TSpeciesFiles.add_mega`) and shows its sheet; "" when the
## name is taken.
func add_mega(suffix: String, item: String) -> String:
	var made: String = TSpeciesFiles.add_mega(project_dir, species_name, suffix, item)
	if not made.is_empty():
		_index = TSpeciesArt.species_index(project_dir)
		changed.emit(made)
	return made


## Sets the stone the Mega form `form_name` Mega Evolves with.
func set_mega_item(form_name: String, item: String) -> void:
	TSpeciesFiles.set_mega_item(project_dir, form_name, item)
	changed.emit(form_name)


## The shown species' fusions, as the game will have them.
func fusions() -> Array[Dictionary]:
	return TSpeciesFiles.fusions_of(project_dir, species_name)


## Adds a fusion to the shown species.
func add_fusion(partner: String, item: String, result: String) -> void:
	var fusion_list: Array[Dictionary] = fusions()
	fusion_list.append({"partner": partner, "item": item, "result": result, "moves": {}})
	TSpeciesFiles.write_fusions(project_dir, species_name, fusion_list)
	changed.emit(species_name)


## Sets `key` (partner, item, result) of the shown species' fusion `index`.
func set_fusion_field(index: int, key: String, value: String) -> void:
	var fusion_list: Array[Dictionary] = fusions()
	if index < 0 or index >= fusion_list.size():
		return
	fusion_list[index][key] = value
	TSpeciesFiles.write_fusions(project_dir, species_name, fusion_list)
	changed.emit(species_name)


## Removes the shown species' fusion `index`.
func remove_fusion(index: int) -> void:
	var fusion_list: Array[Dictionary] = fusions()
	if index < 0 or index >= fusion_list.size():
		return
	fusion_list.remove_at(index)
	TSpeciesFiles.write_fusions(project_dir, species_name, fusion_list)
	changed.emit(species_name)


func _build_mega() -> void:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	if TSpeciesFiles.is_mega(project_dir, species_name):
		box.add_child(_title(&"star", "APP_CREATURES_MEGA_FORM"))
		var row: HBoxContainer = TUi.hbox(TTokens.SPACE_M)
		row.add_child(TUi.label("APP_CREATURES_MEGA_STONE", TTokens.FIELD_LABEL))
		var item: String = TSpeciesFiles.mega_item(project_dir, species_name)
		if not TSpeciesFiles.is_new(project_dir, species_name):
			item = str(TSpeciesFiles.read(project_dir, species_name).get("required_item", TSpeciesFiles.original(species_name).required_item))
		row.add_child(_stone_button(species_name, item))
		var base: String = species_name.get_slice("-", 0)
		var go: Button = TUi.button(tr("APP_CREATURES_OPEN_BASE").format({"species": base}), TTokens.SECONDARY_BUTTON, &"chevron_right")
		go.pressed.connect(func() -> void: show_species(base))
		row.add_child(go)
		box.add_child(row)
		_sheet.add_child(_card(box, TTokens.SPACE_M))
		return
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var title: Control = _title(&"star", "APP_CREATURES_MEGAS")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var add: Button = TUi.button("APP_CREATURES_ADD_MEGA", TTokens.SECONDARY_BUTTON, &"plus")
	add.pressed.connect(ask_add_mega)
	head.add_child(add)
	box.add_child(head)
	box.add_child(TUi.wrapped_label("APP_CREATURES_MEGAS_HINT", TTokens.CAPTION))
	var megas: Array[Dictionary] = TSpeciesFiles.megas_of(project_dir, species_name)
	if megas.is_empty():
		box.add_child(TUi.label("APP_CREATURES_NO_MEGAS", TTokens.SECONDARY_TEXT))
	for mega: Dictionary in megas:
		var row: HBoxContainer = TUi.hbox(TTokens.SPACE_M)
		var form_label: Label = TUi.label(str(mega["name"]), TTokens.CARD_TITLE)
		form_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		form_label.custom_minimum_size = Vector2(200, 0)
		row.add_child(form_label)
		row.add_child(TUi.label("APP_CREATURES_MARK_PROJECT" if bool(mega["own"]) else "APP_CREATURES_MARK_TESSERA", TTokens.CAPTION))
		row.add_child(_stone_button(str(mega["name"]), str(mega["item"])))
		var gap: Control = Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gap)
		var shown: String = str(mega["name"])
		var go: Button = TUi.button("APP_CREATURES_OPEN", TTokens.SECONDARY_BUTTON, &"chevron_right")
		go.pressed.connect(func() -> void: show_species(shown))
		row.add_child(go)
		if bool(mega["own"]):
			row.add_child(_remove_button(func() -> void:
				TSpeciesFiles.delete(project_dir, shown)
				_index = TSpeciesArt.species_index(project_dir)
				changed.emit(shown)
				_build_sheet()))
		box.add_child(_card(row, TTokens.SPACE_S))
	_sheet.add_child(_card(box, TTokens.SPACE_M))


## The button of a Mega form's stone: a picker of the battle's items (any held item can be made a
## stone).
func _stone_button(form_name: String, item: String) -> Button:
	var item_id: String = BattleUtils.to_id(item)
	var button: Button = _picker_button(item, "APP_CREATURES_NO_ITEM")
	button.icon = TBw2EventPanel.item_icon(item_id)
	button.custom_minimum_size = Vector2(240, 0)
	button.pressed.connect(func() -> void:
		_open_picker(button, battle_items(), func(chosen: String) -> void:
			if chosen.is_empty():
				return
			var picked: BattleItem = BattleDex.get_item(chosen)
			set_mega_item(form_name, picked.name if picked != null else chosen)
			_build_sheet(), TBw2EventPanel.item_icon))
	return button


## The ids of the battle's items (what a Pokémon can hold in battle), Mega Stones first.
static func battle_items() -> PackedStringArray:
	var stones: PackedStringArray = PackedStringArray()
	var rest: PackedStringArray = PackedStringArray()
	for id: String in BattleDex.get_all_ids("items"):
		if id.ends_with("ite") or id.ends_with("itex") or id.ends_with("itey") or id.ends_with("itez"):
			stones.append(id)
		else:
			rest.append(id)
	stones.sort()
	rest.sort()
	return stones + rest


func ask_add_mega() -> TDialog:
	var dialog: TDialog = TDialog.new()
	dialog.title = "APP_CREATURES_ADD_MEGA"
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	var suffix: LineEdit = LineEdit.new()
	suffix.text = "Mega" if TSpeciesFiles.megas_of(project_dir, species_name).is_empty() else "Mega-X"
	suffix.custom_minimum_size = Vector2(260, 0)
	grid.add_child(TUi.label("APP_CREATURES_MEGA_SUFFIX", TTokens.FIELD_LABEL))
	grid.add_child(suffix)
	var item: Array[String] = [""]
	var item_button: Button = _picker_button("", "APP_CREATURES_NO_ITEM")
	item_button.pressed.connect(func() -> void:
		_open_picker(item_button, battle_items(), func(chosen: String) -> void:
			var picked: BattleItem = BattleDex.get_item(chosen) if not chosen.is_empty() else null
			item[0] = picked.name if picked != null else ""
			item_button.text = item[0] if not item[0].is_empty() else tr("APP_CREATURES_NO_ITEM")
			item_button.icon = TBw2EventPanel.item_icon(chosen), TBw2EventPanel.item_icon))
	grid.add_child(TUi.label("APP_CREATURES_MEGA_STONE", TTokens.FIELD_LABEL))
	grid.add_child(item_button)
	dialog.content.add_child(grid)
	var problem: Label = TUi.label("", TTokens.CAPTION)
	problem.modulate = Color(1.0, 0.55, 0.55)
	dialog.content.add_child(problem)
	dialog.add_action("UI_CANCEL", TTokens.SECONDARY_BUTTON, true)
	dialog.add_action("APP_EDITOR_CREATE", TTokens.PRIMARY_BUTTON).pressed.connect(func() -> void:
		if item[0].is_empty():
			problem.text = tr("APP_CREATURES_MEGA_NEEDS_STONE")
			return
		var made: String = add_mega(suffix.text, item[0])
		if made.is_empty():
			problem.text = tr("APP_CREATURES_NAME_TAKEN")
			return
		dialog.close()
		_build_sheet())
	TUi.overlay_host(self).add_child(dialog)
	return dialog


func _build_fusion() -> void:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var from: Dictionary = TSpeciesFiles.fused_from(project_dir, species_name)
	if not from.is_empty():
		box.add_child(_title(&"layers", "APP_CREATURES_FUSED_FORM"))
		var text: Label = TUi.wrapped_label(tr("APP_CREATURES_FUSED_FROM").format(from), TTokens.SECONDARY_TEXT)
		text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		box.add_child(text)
		var base: String = str(from["base"])
		var go: Button = TUi.button(tr("APP_CREATURES_OPEN_BASE").format({"species": base}), TTokens.SECONDARY_BUTTON, &"chevron_right")
		go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		go.pressed.connect(func() -> void: show_species(base))
		box.add_child(go)
		_sheet.add_child(_card(box, TTokens.SPACE_M))
		return
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var title: Control = _title(&"layers", "APP_CREATURES_FUSIONS")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var add: Button = TUi.button("APP_CREATURES_ADD_FUSION", TTokens.SECONDARY_BUTTON, &"plus")
	add.pressed.connect(func() -> void:
		add_fusion("", "", "")
		_build_sheet())
	head.add_child(add)
	box.add_child(head)
	box.add_child(TUi.wrapped_label("APP_CREATURES_FUSIONS_HINT", TTokens.CAPTION))
	var fusion_list: Array[Dictionary] = fusions()
	if fusion_list.is_empty():
		box.add_child(TUi.label("APP_CREATURES_NO_FUSIONS", TTokens.SECONDARY_TEXT))
	for i: int in fusion_list.size():
		box.add_child(_fusion_row(i, fusion_list[i]))
	_sheet.add_child(_card(box, TTokens.SPACE_M))


func _fusion_row(index: int, fusion: Dictionary) -> Control:
	var rows: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
	var row: HFlowContainer = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	row.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	var icon_of: Callable = func(shown: String) -> Texture2D: return TSpeciesArt.menu_icon(project_dir, shown, ICON)
	for part: Array in [["partner", "APP_CREATURES_FUSION_PARTNER"], ["result", "APP_CREATURES_FUSION_RESULT"]]:
		var key: String = str(part[0])
		row.add_child(TUi.label(str(part[1]), TTokens.FIELD_LABEL))
		var shown: String = str(fusion.get(key, ""))
		var button: Button = _picker_button(shown, "APP_CREATURES_NONE")
		button.icon = icon_of.call(shown) if not shown.is_empty() else null
		button.custom_minimum_size = Vector2(200, 0)
		button.pressed.connect(func() -> void:
			_open_picker(button, PackedStringArray(), func(chosen: String) -> void:
				set_fusion_field(index, key, chosen)
				_build_sheet(), icon_of))
		row.add_child(button)
	row.add_child(TUi.label("APP_CREATURES_FUSION_ITEM", TTokens.FIELD_LABEL))
	var item: String = str(fusion.get("item", ""))
	var item_id: String = BattleUtils.to_id(item)
	var item_button: Button = _picker_button(item, "APP_CREATURES_NO_ITEM")
	item_button.icon = TBw2EventPanel.item_icon(item_id)
	item_button.custom_minimum_size = Vector2(200, 0)
	item_button.pressed.connect(func() -> void:
		_open_picker(item_button, TBw2EventPanel.item_ids(), func(chosen: String) -> void:
			var made: TItem = TItems.item(StringName(chosen)) if not chosen.is_empty() else null
			set_fusion_field(index, "item", made.name if made != null else chosen)
			_build_sheet(), TBw2EventPanel.item_icon))
	row.add_child(item_button)
	row.add_child(_remove_button(func() -> void:
		remove_fusion(index)
		_build_sheet()))
	rows.add_child(row)
	var moves: Dictionary = fusion.get("moves", {}) as Dictionary
	if not moves.is_empty():
		var changes: PackedStringArray = PackedStringArray()
		for move: Variant in moves:
			changes.append("%s → %s" % [TTrainersPanel.move_name(str(move)), TTrainersPanel.move_name(str(moves[move]))])
		var line: Label = TUi.label(tr("APP_CREATURES_FUSION_MOVES").format({"moves": ", ".join(changes)}), TTokens.CAPTION)
		line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		rows.add_child(line)
	return _card(rows, TTokens.SPACE_S)


## Brings one part of the shown species or form from PokéAPI, the newest the games have, and writes
## it (`API_SECTIONS`): types, stats, abilities, training and body and breeding fields through
## `TSpeciesFiles.sync` (a value the same as Tessera's is left to Tessera); a move list (`levelup`,
## `tm`, `egg`, `tutor`) of the newest game that teaches by level (`TPokeApi.learnset_of`), in
## place of the shown one; the Pokédex entry (`dex`): category and text in each of the game's
## languages PokéAPI has (the newest game's), height, weight, color and shape. A form takes its own
## variety (Zoroark of Hisui), the species' data (catch rate, growth, Pokédex) from its species.
## Returns {written: [what changed], skipped_moves, variety_found, error}.
func sync_section(section: String) -> Dictionary:
	var shown: String = species_name
	var base: String = base_of(shown)
	var api: TPokeApi = TPokeApi.new(self)
	var answers: Dictionary = await api.form_bundle(shown, base)
	if answers.is_empty():
		_toast(tr(api.error), TToast.KIND_ERROR)
		return {"written": PackedStringArray(), "error": api.error}
	var data: Dictionary = TPokeApi.to_fields(answers, func(api_name: String) -> String: return TSpeciesFiles.name_from_api(project_dir, api_name))
	var fields: Dictionary = data["fields"] as Dictionary
	var written: PackedStringArray = PackedStringArray()
	if ["levelup", "tm", "egg", "tutor"].has(section):
		var lists: Dictionary = TSpeciesFiles.value(project_dir, shown, "learnset") as Dictionary
		lists = lists.duplicate(true) if lists != null else {}
		var brought: Array = (fields.get("learnset", {}) as Dictionary).get(section, []) as Array
		if not TSpeciesFiles.same("learnset", {section: lists.get(section, [])}, {section: brought}):
			lists[section] = brought
			var tessera: Variant = TSpeciesFiles.original_value(shown, "learnset")
			var same_as_tessera: bool = tessera is Dictionary and not TSpeciesFiles.is_new(project_dir, shown) and TSpeciesFiles.same("learnset", lists, tessera)
			var stored: Variant = lists
			if same_as_tessera:
				stored = null
			TSpeciesFiles.set_field(project_dir, shown, "learnset", stored)
			written.append(section)
	elif section == "dex":
		var art: TSpeciesArt = art_of_shown()
		var entry: Dictionary = art.dex_entry()
		entry.erase("source")
		var brought_dex: Dictionary = TPokeApi.dex_of(answers["species"] as Dictionary, TGameTexts.languages(project_dir))
		for key: String in ["category", "text"]:
			var by_language: Dictionary = entry.get(key, {}) as Dictionary if entry.get(key) is Dictionary else {}
			by_language.merge(brought_dex[key] as Dictionary, true)
			entry[key] = by_language
		for key: String in ["color", "shape"]:
			if brought_dex.has(key):
				entry[key] = brought_dex[key]
		entry["height"] = float(fields.get("height_m", entry.get("height", 0.0)))
		entry["weight"] = float(fields.get("weight_kg", entry.get("weight", 0.0)))
		art.save_dex_entry(entry)
		written.append_array(PackedStringArray((brought_dex["text"] as Dictionary).keys()))
	else:
		var wanted: Dictionary = {}
		for key: String in API_SECTIONS.get(section, PackedStringArray()):
			if fields.has(key):
				wanted[key] = fields[key]
		written = TSpeciesFiles.sync(project_dir, shown, wanted)
	changed.emit(shown)
	_mark_listed(shown)
	if species_name == shown:
		_build_sheet()
	var text: String = tr("APP_POKEAPI_SECTION_DONE").format({"count": written.size()}) if not written.is_empty() else tr("APP_POKEAPI_SECTION_SAME")
	if not bool(answers.get("variety_found", true)):
		text += " " + tr("APP_POKEAPI_SECTION_NO_FORM").format({"species": base})
	_toast(text, TToast.KIND_SUCCESS)
	return {"written": written, "skipped_moves": data["skipped_moves"], "variety_found": answers.get("variety_found", true), "error": ""}


## A card's title with PokéAPI's button for `section` at its end.
func _section_head(icon: StringName, key: String, section: String) -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var title: Control = _title(icon, key)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	row.add_child(_api_button(section))
	return row


## PokéAPI's button of a part of the sheet: brings it (`sync_section`) while it shows it is working.
func _api_button(section: String) -> Button:
	var button: Button = TUi.button("PokéAPI", TTokens.SECONDARY_BUTTON, &"download")
	button.name = "Api_" + section
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.tooltip_text = tr("APP_POKEAPI_SECTION_TIP")
	button.pressed.connect(func() -> void:
		button.disabled = true
		await sync_section(section)
		if is_instance_valid(button):
			button.disabled = false)
	return button


## The shown species' or form's graphics and data files (`TSpeciesArt`).
func art_of_shown() -> TSpeciesArt:
	var art: TSpeciesArt = TSpeciesArt.new(project_dir)
	var base: String = base_of(species_name)
	art.set_species(species_name, base if base != species_name else "")
	return art


func _build_dex() -> void:
	var art: TSpeciesArt = art_of_shown()
	var value: Dictionary = art.dex_entry()
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_M)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(_mark(&"info"))
	head.add_child(TUi.label("APP_SPECIES_ART_PAGE_DEX", TTokens.CARD_TITLE))
	var tags: Dictionary = {"project": "APP_SPECIES_ART_TAG_PROJECT", "default": "APP_SPECIES_ART_TAG_DEFAULT", "inherited": "APP_SPECIES_ART_TAG_FALLBACK"}
	var tag: Label = TUi.label(str(tags.get(str(value.get("source", "")), "APP_SPECIES_ART_TAG_NONE")), TTokens.CAPTION)
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(tag)
	head.add_child(TUi.label("APP_TRAINERS_LANGUAGE", TTokens.FIELD_LABEL))
	dex_language = TLanguageSelect.new(project_dir)
	dex_language.language_chosen.connect(func(_code: String) -> void: _build_sheet())
	head.add_child(dex_language)
	head.add_child(_api_button("dex"))
	box.add_child(head)
	var language: String = dex_language.language()
	dex_shown_language = language
	var numbers: HFlowContainer = HFlowContainer.new()
	numbers.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	numbers.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	dex_category = LineEdit.new()
	dex_category.placeholder_text = "APP_SPECIES_ART_DEX_CATEGORY"
	dex_category.custom_minimum_size = Vector2(240, TTokens.TOUCH_MIN)
	dex_category.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	dex_category.text = str((value.get("category", {}) as Dictionary).get(language, "")) if value.get("category") is Dictionary else ""
	dex_category.text_submitted.connect(func(_t: String) -> void: save_dex())
	dex_category.focus_exited.connect(save_dex)
	numbers.add_child(dex_category)
	dex_height = _spin(0.0, 100.0, 0.1, float(value.get("height", 0.0)), func(_v: float) -> void: save_dex())
	dex_height.suffix = " m"
	dex_height.custom_minimum_size = Vector2(130, 0)
	dex_height.tooltip_text = "APP_SPECIES_ART_DEX_HEIGHT"
	numbers.add_child(dex_height)
	dex_weight = _spin(0.0, 1000.0, 0.1, float(value.get("weight", 0.0)), func(_v: float) -> void: save_dex())
	dex_weight.suffix = " kg"
	dex_weight.custom_minimum_size = Vector2(150, 0)
	dex_weight.tooltip_text = "APP_SPECIES_ART_DEX_WEIGHT"
	numbers.add_child(dex_weight)
	dex_color = _dex_picker(TSpeciesArt.COLORS, "COLOR", str(value.get("color", "")), "APP_SPECIES_ART_DEX_COLOR")
	numbers.add_child(dex_color)
	dex_shape = _dex_picker(TSpeciesArt.SHAPES, "SHAPE", str(value.get("shape", "")), "APP_SPECIES_ART_DEX_SHAPE")
	numbers.add_child(dex_shape)
	box.add_child(numbers)
	dex_text = TextEdit.new()
	dex_text.placeholder_text = "APP_SPECIES_ART_DEX_TEXT"
	dex_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	dex_text.custom_minimum_size = Vector2(0, 120)
	dex_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	dex_text.text = str((value.get("text", {}) as Dictionary).get(language, "")) if value.get("text") is Dictionary else ""
	dex_text.focus_exited.connect(save_dex)
	box.add_child(dex_text)
	_sheet.add_child(_card(box, TTokens.SPACE_M))


func _dex_picker(values: PackedStringArray, kind: String, chosen: String, tip: String) -> OptionButton:
	var picker: OptionButton = OptionButton.new()
	picker.tooltip_text = tip
	picker.custom_minimum_size = Vector2(160, TTokens.TOUCH_MIN)
	for entry: String in values:
		picker.add_item("APP_SPECIES_ART_%s_%s" % [kind, entry.to_upper()])
	picker.select(maxi(0, values.find(chosen)))
	picker.item_selected.connect(func(_i: int) -> void: save_dex())
	return picker


## Writes the Pokédex page's fields as the shown form's entry (the category and text in the language
## shown; the other languages keep theirs).
func save_dex() -> void:
	if dex_text == null or not is_instance_valid(dex_text) or species_name.is_empty():
		return
	var art: TSpeciesArt = art_of_shown()
	var value: Dictionary = art.dex_entry()
	value.erase("source")
	var language: String = dex_shown_language
	var category: Dictionary = value.get("category", {}) as Dictionary if value.get("category") is Dictionary else {}
	var text: Dictionary = value.get("text", {}) as Dictionary if value.get("text") is Dictionary else {}
	category[language] = dex_category.text
	text[language] = dex_text.text
	value["category"] = category
	value["text"] = text
	value["height"] = snappedf(dex_height.value, 0.1)
	value["weight"] = snappedf(dex_weight.value, 0.1)
	value["color"] = TSpeciesArt.COLORS[dex_color.selected]
	value["shape"] = TSpeciesArt.SHAPES[dex_shape.selected]
	art.save_dex_entry(value)
	changed.emit(species_name)


func _build_map() -> void:
	var art: TSpeciesArt = art_of_shown()
	var value: Dictionary = art.profile()
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_M)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(_mark(&"map"))
	head.add_child(TUi.label("APP_SPECIES_ART_PAGE_MAP", TTokens.CARD_TITLE))
	head.add_child(TUi.label("APP_SPECIES_ART_TAG_PROJECT" if not value.is_empty() else "APP_SPECIES_ART_TAG_DEFAULT", TTokens.CAPTION))
	box.add_child(head)
	box.add_child(TUi.wrapped_label("APP_SPECIES_ART_MAP_INFO", TTokens.SECONDARY_TEXT))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_L)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	box.add_child(grid)
	map_pickers.clear()
	var auto: String = tr("APP_SPECIES_ART_MAP_AUTO")
	var walking: TBw2WildProfile.Locomotion = TBw2WildProfile.default_locomotion(art.species, false)
	var behavior: TBw2WildProfile.Behavior = TBw2WildProfile.default_behavior(art.species)
	var sleeps_key: String = "APP_SPECIES_ART_MAP_SLEEPS_YES" if TBw2WildProfile.default_sleeps(art.species) else "APP_SPECIES_ART_MAP_SLEEPS_NO"
	var sleeps_set: int = -1
	if value.has("sleeps"):
		sleeps_set = 0 if bool(value["sleeps"]) else 1
	var rows: Array[Array] = [
		["APP_SPECIES_ART_MAP_LOCOMOTION", "locomotion", "%s (%s)" % [auto, tr(TSpeciesGraphicsScreen.LOCOMOTION_KEYS[walking])], TSpeciesGraphicsScreen.LOCOMOTION_KEYS, TBw2WildProfile.NAMES.find(str(value.get("locomotion", "")))],
		["APP_SPECIES_ART_MAP_BEHAVIOR", "behavior", "%s (%s)" % [auto, tr(TSpeciesGraphicsScreen.BEHAVIOR_KEYS[behavior])], TSpeciesGraphicsScreen.BEHAVIOR_KEYS, TBw2WildProfile.BEHAVIOR_NAMES.find(str(value.get("behavior", "")))],
		["APP_SPECIES_ART_MAP_SLEEPS", "sleeps", "%s (%s)" % [auto, tr(sleeps_key)], PackedStringArray(["APP_SPECIES_ART_MAP_SLEEPS_YES", "APP_SPECIES_ART_MAP_SLEEPS_NO"]), sleeps_set],
	]
	for row: Array in rows:
		grid.add_child(TUi.label(str(row[0]), TTokens.FIELD_LABEL))
		var picker: OptionButton = OptionButton.new()
		picker.custom_minimum_size = Vector2(240, 0)
		picker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		picker.add_item(str(row[2]))
		for key: String in row[3] as PackedStringArray:
			picker.add_item(tr(key))
		picker.select(int(row[4]) + 1)
		var key_name: String = str(row[1])
		picker.item_selected.connect(func(i: int) -> void: set_profile(key_name, i))
		grid.add_child(picker)
		map_pickers.append(picker)
	_sheet.add_child(_card(box, TTokens.SPACE_M))


## Sets one of the shown form's map choices (`index` 0 is Auto: the key is left out) and writes it.
func set_profile(key: String, index: int) -> void:
	var art: TSpeciesArt = art_of_shown()
	var value: Dictionary = art.profile()
	if index == 0:
		value.erase(key)
	else:
		match key:
			"locomotion":
				value[key] = TBw2WildProfile.NAMES[index - 1]
			"behavior":
				value[key] = TBw2WildProfile.BEHAVIOR_NAMES[index - 1]
			"sleeps":
				value[key] = index == 1
	art.save_profile(value)
	changed.emit(species_name)


## Shows the missing sprites report in place of the sheet (looked at again each time it opens).
func show_sprite_report() -> void:
	if report == null:
		report = TSpriteReport.new(project_dir)
		report.form_chosen.connect(func(form_name: String) -> void:
			page = PAGE_GRAPHICS
			show_species(form_name))
		_scroll.get_parent().add_child(report)
	else:
		report.scan()
	_top.visible = false
	_scroll.visible = false
	if graphics != null:
		graphics.visible = false
	report.visible = true
	report.refresh()


func _show_graphics() -> void:
	if graphics == null:
		graphics = TSpeciesGraphicsScreen.new(null, project_dir, "", true)
		graphics.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_scroll.get_parent().add_child(graphics)
	_scroll.visible = false
	graphics.visible = true
	graphics.select_species(species_name)


## Shows one page of the sheet.
func show_page(index: int) -> void:
	page = index
	_build_sheet.call_deferred()


func _build_battle() -> void:
	var row: HFlowContainer = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	row.add_theme_constant_override("v_separation", TTokens.SPACE_M)
	row.add_child(_types_card())
	row.add_child(_abilities_card())
	_sheet.add_child(row)
	_sheet.add_child(_stats_card())
	var lower: HFlowContainer = HFlowContainer.new()
	lower.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	lower.add_theme_constant_override("v_separation", TTokens.SPACE_M)
	lower.add_child(_training_card())
	lower.add_child(_breeding_card())
	_sheet.add_child(lower)


func _header() -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_L)
	var picture: TextureRect = TextureRect.new()
	picture.texture = TSpeciesArt.menu_icon(project_dir, species_name, 64)
	picture.custom_minimum_size = Vector2(64, 64)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(picture)
	var text: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var own: bool = TSpeciesFiles.is_new(project_dir, species_name)
	var title: Label = TUi.label("#%03d  %s" % [number_of(species_name), species_name], TTokens.TITLE)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.add_child(title)
	var changes: Dictionary = TSpeciesFiles.read(project_dir, species_name)
	var status_key: String = "APP_CREATURES_OWN" if own else ("APP_CREATURES_CHANGED" if not changes.is_empty() else "APP_CREATURES_ORIGINAL")
	text.add_child(TUi.label(status_key, TTokens.CAPTION))
	var forms: Array = forms_of(species_name)
	if forms.size() > 1:
		var form_row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
		form_row.add_child(TUi.label("APP_CREATURES_FORM", TTokens.FIELD_LABEL))
		form_row.add_child(_form_picker(forms))
		text.add_child(form_row)
	row.add_child(text)
	var api: Button = TUi.button("APP_POKEAPI_SYNC", TTokens.SECONDARY_BUTTON, &"download")
	api.tooltip_text = "APP_POKEAPI_SYNC_HINT"
	api.pressed.connect(func() -> void:
		api.disabled = true
		await sync_from_api()
		if is_instance_valid(api):
			api.disabled = false)
	row.add_child(api)
	if own:
		row.add_child(TUi.label("APP_CREATURES_NUMBER", TTokens.FIELD_LABEL))
		var number: SpinBox = _spin(1, 9999, 1, float(number_of(species_name)), func(v: float) -> void:
			set_field("num", int(v))
			title.text = "#%03d  %s" % [int(v), species_name])
		number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(number)
		var delete: Button = TUi.button("APP_CREATURES_DELETE", TTokens.SECONDARY_BUTTON, &"trash")
		delete.pressed.connect(ask_delete_species)
		row.add_child(delete)
	else:
		var restore: Button = TUi.button("APP_CREATURES_RESTORE", TTokens.SECONDARY_BUTTON, &"reset")
		restore.disabled = changes.is_empty()
		restore.pressed.connect(ask_restore)
		row.add_child(restore)
	return _card(row, TTokens.SPACE_M)


## The header's form picker: the species and each of its forms (regional, Mega, Gigantamax, battle
## and cosmetic forms...); choosing one shows its sheet.
func _form_picker(forms: Array) -> OptionButton:
	var picker: OptionButton = OptionButton.new()
	picker.name = "FormPicker"
	picker.fit_to_longest_item = false
	picker.custom_minimum_size = Vector2(200, 0)
	picker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var names: PackedStringArray = PackedStringArray()
	for form: Variant in forms:
		var forme: String = str((form as Dictionary).get("forme", ""))
		picker.add_item(tr("APP_SPECIES_ART_FORM_BASE") if forme.is_empty() else forme.replace("-", " "))
		names.append(str((form as Dictionary).get("name", "")))
	picker.select(maxi(names.find(species_name), 0))
	picker.item_selected.connect(func(i: int) -> void: show_species(names[i]))
	return picker


## Brings the shown species' data from PokéAPI (`TPokeApi`): what differs from Tessera's is written
## Brings the shown species' data from PokéAPI: what differs from Tessera's is written to the project
## (`TPokeApi`, `TSpeciesFiles.sync`), and its forms as `TSpeciesBuilder` makes them with the Showdown
## layer (`TSpeciesFiles.sync_forms`: a form's battle numbers that differ, a form Tessera lacks added
## whole). Returns {written, forms_written, forms_added, skipped_moves, game, error} and says it in a
## toast.
func sync_from_api() -> Dictionary:
	var shown: String = species_name
	var api: TPokeApi = TPokeApi.new(self)
	var answers: Dictionary = await api.bundle(TPokeApi.slug(shown))
	if answers.is_empty():
		_toast(tr(api.error), TToast.KIND_ERROR)
		return {"error": api.error}
	var data: Dictionary = TPokeApi.to_fields(answers, func(api_name: String) -> String: return TSpeciesFiles.name_from_api(project_dir, api_name))
	var written: PackedStringArray = TSpeciesFiles.sync(project_dir, shown, data["fields"] as Dictionary)
	var builder: TSpeciesBuilder = TSpeciesBuilder.new(self)
	var entries: Dictionary = await builder.build(int(data["num"]))
	var forms: Dictionary = TSpeciesFiles.sync_forms(project_dir, shown, entries) if not entries.is_empty() else {"written": PackedStringArray(), "added": PackedStringArray()}
	changed.emit(shown)
	if not (forms["added"] as PackedStringArray).is_empty():
		_index = TSpeciesArt.species_index(project_dir)
		refresh_list()
	_mark_listed(shown)
	if species_name == shown:
		_build_sheet()
	var text: String = _sync_text(written.size(), data["skipped_moves"] as PackedStringArray)
	if not (forms["written"] as PackedStringArray).is_empty() or not (forms["added"] as PackedStringArray).is_empty():
		text += " " + tr("APP_POKEAPI_FORMS_SYNCED").format({"written": (forms["written"] as PackedStringArray).size(), "added": (forms["added"] as PackedStringArray).size()})
	_toast(text, TToast.KIND_SUCCESS)
	return {"written": written, "forms_written": forms["written"], "forms_added": forms["added"], "skipped_moves": data["skipped_moves"],
		"game": data["learnset_game"], "error": ""}


## Makes a species of the project's own from PokéAPI, by name or National Dex number, with all its
## forms (`TSpeciesBuilder` with the Showdown layer, `TSpeciesFiles.create_from_builder`), and shows
## it. Returns {name, forms, error}.
func import_from_api(name_or_number: String) -> Dictionary:
	var api: TPokeApi = TPokeApi.new(self)
	var answers: Dictionary = await api.bundle(name_or_number)
	if answers.is_empty():
		return {"name": "", "error": api.error}
	var data: Dictionary = TPokeApi.to_fields(answers, func(api_name: String) -> String: return TSpeciesFiles.name_from_api(project_dir, api_name))
	var builder: TSpeciesBuilder = TSpeciesBuilder.new(self)
	var entries: Dictionary = await builder.build(int(data["num"]))
	if entries.is_empty():
		return {"name": "", "error": builder.api.error if not builder.api.error.is_empty() else "APP_POKEAPI_ERROR_NETWORK"}
	var base: String = ""
	for id: String in entries:
		var raw: Dictionary = entries[id] as Dictionary
		if str(raw.get("baseSpecies", "")).is_empty():
			base = str(raw.get("name", ""))
	var why: String = TSpeciesFiles.name_problem(project_dir, base)
	if not why.is_empty():
		return {"name": "", "error": why}
	var made: String = TSpeciesFiles.create_from_builder(project_dir, entries, data["fields"] as Dictionary)
	_index = TSpeciesArt.species_index(project_dir)
	search.text = ""
	refresh_list()
	show_species(made)
	_toast(tr("APP_POKEAPI_IMPORTED").format({"species": made, "forms": entries.size() - 1}), TToast.KIND_SUCCESS)
	return {"name": made, "forms": entries.size() - 1, "skipped_moves": data["skipped_moves"], "game": data["learnset_game"], "error": ""}


func _sync_text(fields: int, skipped: PackedStringArray) -> String:
	var text: String = tr("APP_POKEAPI_SYNCED").format({"count": fields})
	if not skipped.is_empty():
		text += " " + tr("APP_POKEAPI_SKIPPED_MOVES").format({"moves": ", ".join(skipped)})
	return text


func _toast(text: String, kind: StringName) -> void:
	if is_inside_tree():
		TToast.show_message(self, text, kind)


## A species' Pokédex number (the project's for one of its own).
func number_of(name_shown: String) -> int:
	if TSpeciesFiles.is_new(project_dir, name_shown):
		return int(TSpeciesFiles.value(project_dir, name_shown, "num"))
	var species: BattleSpecies = TSpeciesFiles.original(name_shown)
	return species.num if species != null else 0


## Makes a species of the project's own (`TSpeciesFiles.create`), lists and shows it; returns its
## name, or "" when the name cannot be used.
func new_species(new_name: String, num: int, copy_of: String = "") -> String:
	var made: String = TSpeciesFiles.create(project_dir, new_name, num, copy_of)
	if made.is_empty():
		return ""
	_index = TSpeciesArt.species_index(project_dir)
	search.text = ""
	refresh_list()
	show_species(made)
	return made


## Deletes the shown species of the project's own.
func delete_species() -> void:
	if not TSpeciesFiles.is_new(project_dir, species_name):
		return
	TSpeciesFiles.delete(project_dir, species_name)
	changed.emit(species_name)
	_index = TSpeciesArt.species_index(project_dir)
	refresh_list()
	show_species(_listed[0] if not _listed.is_empty() else "")


## The New species dialog: its name, its Pokédex number (the next free one) and, if wanted, a
## species whose data it starts from.
func ask_new_species() -> TDialog:
	var dialog: TDialog = TDialog.new()
	dialog.title = "APP_CREATURES_NEW"
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	var field: LineEdit = LineEdit.new()
	field.placeholder_text = "APP_CREATURES_NEW_NAME"
	field.custom_minimum_size = Vector2(260, 0)
	grid.add_child(TUi.label("APP_CREATURES_NEW_NAME", TTokens.FIELD_LABEL))
	grid.add_child(field)
	var number: SpinBox = _spin(1, 9999, 1, float(TSpeciesFiles.next_number(project_dir)), func(_v: float) -> void: pass)
	grid.add_child(TUi.label("APP_CREATURES_NUMBER", TTokens.FIELD_LABEL))
	grid.add_child(number)
	var base: Array[String] = [""]
	var base_button: Button = _picker_button("", "APP_CREATURES_NEW_FROM_NONE")
	base_button.pressed.connect(func() -> void:
		_open_picker(base_button, PackedStringArray(), func(chosen: String) -> void:
			base[0] = chosen
			base_button.text = chosen if not chosen.is_empty() else tr("APP_CREATURES_NEW_FROM_NONE"), func(shown: String) -> Texture2D: return TSpeciesArt.menu_icon(project_dir, shown, ICON)))
	grid.add_child(TUi.label("APP_CREATURES_NEW_FROM", TTokens.FIELD_LABEL))
	grid.add_child(base_button)
	dialog.content.add_child(grid)
	var from_api: CheckBox = CheckBox.new()
	from_api.text = "APP_POKEAPI_IMPORT"
	from_api.tooltip_text = "APP_POKEAPI_IMPORT_HINT"
	from_api.toggled.connect(func(on: bool) -> void:
		number.editable = not on
		base_button.disabled = on)
	dialog.content.add_child(from_api)
	var problem: Label = TUi.label("", TTokens.CAPTION)
	problem.modulate = Color(1.0, 0.55, 0.55)
	dialog.content.add_child(problem)
	dialog.add_action("UI_CANCEL", TTokens.SECONDARY_BUTTON, true)
	dialog.add_action("APP_EDITOR_CREATE", TTokens.PRIMARY_BUTTON).pressed.connect(func() -> void:
		var wanted: String = field.text.strip_edges()
		if from_api.button_pressed:
			problem.text = tr("APP_POKEAPI_WORKING")
			var result: Dictionary = await import_from_api(wanted)
			if not str(result["error"]).is_empty():
				problem.text = tr(str(result["error"]))
				return
			dialog.close()
			return
		var why: String = TSpeciesFiles.name_problem(project_dir, wanted)
		problem.text = why
		if not why.is_empty():
			return
		new_species(wanted, int(number.value), base[0])
		dialog.close())
	dialog.open(self)
	field.grab_focus.call_deferred()
	return dialog


func ask_delete_species() -> TConfirmDialog:
	var d: TConfirmDialog = TConfirmDialog.ask(self, tr("APP_CREATURES_DELETE"), tr("APP_CREATURES_DELETE_ASK").format({"species": species_name}), tr("APP_CREATURES_DELETE"), true)
	d.confirmed.connect(delete_species)
	return d


func ask_restore() -> TConfirmDialog:
	var d: TConfirmDialog = TConfirmDialog.ask(self, tr("APP_CREATURES_RESTORE"), tr("APP_CREATURES_RESTORE_ASK").format({"species": species_name}), tr("APP_CREATURES_RESTORE"), true)
	d.confirmed.connect(restore_original)
	return d


func _types_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	box.add_child(_section_head(&"layers", "APP_CREATURES_TYPES", "types"))
	var current: Array = TSpeciesFiles.value(project_dir, species_name, "types") as Array
	var names: PackedStringArray = type_names()
	for slot: int in 2:
		var picker: OptionButton = OptionButton.new()
		picker.fit_to_longest_item = false
		picker.custom_minimum_size = Vector2(180, 0)
		if slot == 1:
			picker.add_item(tr("APP_CREATURES_NONE"))
		for type_name: String in names:
			picker.add_item(type_name)
		var chosen: String = str(current[slot]) if slot < current.size() else ""
		picker.select(maxi(0, names.find(chosen) + (1 if slot == 1 else 0)) if not chosen.is_empty() or slot == 0 else 0)
		picker.item_selected.connect(func(i: int) -> void:
			var types: Array = (TSpeciesFiles.value(project_dir, species_name, "types") as Array).duplicate()
			var picked: String = picker.get_item_text(i) if not (slot == 1 and i == 0) else ""
			while types.size() < 2:
				types.append("")
			types[slot] = picked
			var kept: Array = []
			for type_name: Variant in types:
				if not str(type_name).is_empty() and not kept.has(str(type_name)):
					kept.append(str(type_name))
			set_field("types", kept)
			_build_sheet())
		box.add_child(picker)
	return _card(box, TTokens.SPACE_M)


func _abilities_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	box.add_child(_section_head(&"star", "APP_CREATURES_ABILITIES", "abilities"))
	var current: Dictionary = TSpeciesFiles.value(project_dir, species_name, "abilities") as Dictionary
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_S)
	for slot: Array in [["0", "APP_CREATURES_ABILITY_1"], ["1", "APP_CREATURES_ABILITY_2"], ["H", "APP_CREATURES_ABILITY_HIDDEN"]]:
		var key: String = str(slot[0])
		grid.add_child(TUi.label(str(slot[1]), TTokens.FIELD_LABEL))
		var id: String = str(current.get(key, ""))
		var button: Button = _picker_button(ability_name(id), "APP_CREATURES_NONE")
		button.custom_minimum_size = Vector2(220, 0)
		button.pressed.connect(func() -> void:
			_open_picker(button, ability_list(), func(chosen: String) -> void:
				var abilities: Dictionary = (TSpeciesFiles.value(project_dir, species_name, "abilities") as Dictionary).duplicate()
				if chosen.is_empty():
					if key == "0":
						return
					abilities.erase(key)
				else:
					abilities[key] = ability_id_of(chosen)
				set_field("abilities", abilities)
				_build_sheet()))
		grid.add_child(button)
	box.add_child(grid)
	return _card(box, TTokens.SPACE_M)


func _stats_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	box.add_child(_section_head(&"chart", "APP_CREATURES_STATS", "stats"))
	var stats: Dictionary = TSpeciesFiles.value(project_dir, species_name, "base_stats") as Dictionary
	var original: Dictionary = stats if TSpeciesFiles.is_new(project_dir, species_name) else TSpeciesFiles.original_value(species_name, "base_stats") as Dictionary
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_XS)
	var total: Label = TUi.label("", TTokens.BODY_STRONG)
	total.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var spins: Dictionary[String, SpinBox] = {}
	var show_total: Callable = func() -> void:
		var sum: int = 0
		for stat: String in TSpeciesFiles.STATS:
			sum += int(spins[stat].value)
		total.text = tr("APP_CREATURES_TOTAL").format({"total": sum})
	for stat: String in TSpeciesFiles.STATS:
		grid.add_child(TUi.label("APP_CREATURES_STAT_" + stat.to_upper(), TTokens.FIELD_LABEL))
		var spin: SpinBox = SpinBox.new()
		spin.min_value = 1
		spin.max_value = STAT_MAX
		spin.value = int(stats.get(stat, 1))
		spins[stat] = spin
		grid.add_child(spin)
		var bar: ProgressBar = ProgressBar.new()
		bar.max_value = STAT_MAX
		bar.value = spin.value
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(260, 12)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(bar)
		var was: Label = TUi.label("", TTokens.CAPTION)
		was.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		was.custom_minimum_size = Vector2(110, 0)
		var show_was: Callable = func(v: float) -> void:
			was.text = tr("APP_CREATURES_WAS").format({"value": int(original.get(stat, 1))}) if int(v) != int(original.get(stat, 1)) else ""
		show_was.call(spin.value)
		grid.add_child(was)
		spin.value_changed.connect(func(v: float) -> void:
			bar.value = v
			show_was.call(v)
			show_total.call()
			var written: Dictionary = {}
			for each: String in TSpeciesFiles.STATS:
				written[each] = int(spins[each].value)
			set_field("base_stats", written))
	show_total.call()
	box.add_child(grid)
	box.add_child(total)
	return _card(box, TTokens.SPACE_M)


func _training_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	box.add_child(_section_head(&"percent", "APP_CREATURES_TRAINING", "training"))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_XS)
	grid.add_child(TUi.label("APP_CREATURES_CATCH_RATE", TTokens.FIELD_LABEL))
	grid.add_child(_spin(0, 255, 1, float(TSpeciesFiles.value(project_dir, species_name, "catch_rate")), func(v: float) -> void: set_field("catch_rate", int(v))))
	grid.add_child(TUi.label("APP_CREATURES_BASE_EXP", TTokens.FIELD_LABEL))
	grid.add_child(_spin(0, 1000, 1, float(TSpeciesFiles.value(project_dir, species_name, "base_exp")), func(v: float) -> void: set_field("base_exp", int(v))))
	grid.add_child(TUi.label("APP_CREATURES_GROWTH", TTokens.FIELD_LABEL))
	var growth: OptionButton = OptionButton.new()
	growth.fit_to_longest_item = false
	for curve: String in TPokemonGrowth.CURVES:
		growth.add_item(tr("APP_CREATURES_GROWTH_" + curve.to_upper()))
	growth.select(maxi(0, TPokemonGrowth.CURVES.find(str(TSpeciesFiles.value(project_dir, species_name, "growth")))))
	growth.item_selected.connect(func(i: int) -> void: set_field("growth", TPokemonGrowth.CURVES[i]))
	grid.add_child(growth)
	box.add_child(grid)
	box.add_child(TUi.label("APP_CREATURES_EV_YIELD", TTokens.FIELD_LABEL))
	var evs: Dictionary = TSpeciesFiles.value(project_dir, species_name, "ev_yield") as Dictionary
	var ev_row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var ev_spins: Dictionary[String, SpinBox] = {}
	for stat: String in TSpeciesFiles.STATS:
		var column: VBoxContainer = TUi.vbox(0)
		column.add_child(TUi.label("APP_CREATURES_STAT_" + stat.to_upper(), TTokens.CAPTION))
		var spin: SpinBox = _spin(0, 3, 1, float(evs.get(stat, 0)), func(_v: float) -> void:
			var written: Dictionary = {}
			for each: String in TSpeciesFiles.STATS:
				written[each] = int(ev_spins[each].value)
			set_field("ev_yield", written))
		ev_spins[stat] = spin
		column.add_child(spin)
		ev_row.add_child(column)
	box.add_child(ev_row)
	return _card(box, TTokens.SPACE_M)


func _breeding_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	box.add_child(_section_head(&"info", "APP_CREATURES_BREEDING", "breeding"))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_XS)
	var gender: String = str(TSpeciesFiles.value(project_dir, species_name, "gender"))
	var ratio: Dictionary = TSpeciesFiles.value(project_dir, species_name, "gender_ratio") as Dictionary
	var mode: OptionButton = OptionButton.new()
	mode.fit_to_longest_item = false
	for key: String in GENDER_MODES:
		mode.add_item(tr(key))
	mode.select(["", "M", "F", "N"].find(gender) if ["", "M", "F", "N"].has(gender) else 0)
	var female: SpinBox = _spin(0, 100, 0.5, float(ratio.get("F", 0.5)) * 100.0, func(v: float) -> void:
		set_field("gender_ratio", {"M": snappedf(1.0 - v / 100.0, 0.0001), "F": snappedf(v / 100.0, 0.0001)}))
	female.suffix = "%"
	female.editable = gender.is_empty()
	mode.item_selected.connect(func(i: int) -> void:
		set_field("gender", ["", "M", "F", "N"][i])
		female.editable = i == 0)
	grid.add_child(TUi.label("APP_CREATURES_GENDER", TTokens.FIELD_LABEL))
	grid.add_child(mode)
	grid.add_child(TUi.label("APP_CREATURES_FEMALE", TTokens.FIELD_LABEL))
	grid.add_child(female)
	grid.add_child(TUi.label("APP_CREATURES_HEIGHT", TTokens.FIELD_LABEL))
	var height: SpinBox = _spin(0.1, 100.0, 0.1, float(TSpeciesFiles.value(project_dir, species_name, "height_m")), func(v: float) -> void: set_field("height_m", snappedf(v, 0.1)))
	height.suffix = "m"
	grid.add_child(height)
	grid.add_child(TUi.label("APP_CREATURES_WEIGHT", TTokens.FIELD_LABEL))
	var weight: SpinBox = _spin(0.1, 1000.0, 0.1, float(TSpeciesFiles.value(project_dir, species_name, "weight_kg")), func(v: float) -> void: set_field("weight_kg", snappedf(v, 0.1)))
	weight.suffix = "kg"
	grid.add_child(weight)
	var groups: Array = TSpeciesFiles.value(project_dir, species_name, "egg_groups") as Array
	for slot: int in 2:
		grid.add_child(TUi.label("APP_CREATURES_EGG_GROUP", TTokens.FIELD_LABEL))
		var picker: OptionButton = OptionButton.new()
		picker.fit_to_longest_item = false
		if slot == 1:
			picker.add_item(tr("APP_CREATURES_NONE"))
		for group: String in TSpeciesFiles.EGG_GROUPS:
			picker.add_item(group)
		var chosen: String = str(groups[slot]) if slot < groups.size() else ""
		var at: int = TSpeciesFiles.EGG_GROUPS.find(chosen)
		picker.select((at + (1 if slot == 1 else 0)) if at >= 0 else 0)
		picker.item_selected.connect(func(i: int) -> void:
			var now: Array = (TSpeciesFiles.value(project_dir, species_name, "egg_groups") as Array).duplicate()
			while now.size() < 2:
				now.append("")
			now[slot] = picker.get_item_text(i) if not (slot == 1 and i == 0) else ""
			var kept: Array = []
			for group: Variant in now:
				if not str(group).is_empty() and not kept.has(str(group)):
					kept.append(str(group))
			set_field("egg_groups", kept))
		grid.add_child(picker)
	box.add_child(grid)
	return _card(box, TTokens.SPACE_M)


## The learnset as the game will see it (the project's, else Tessera's).
func learnset() -> Dictionary:
	return (TSpeciesFiles.value(project_dir, species_name, "learnset") as Dictionary).duplicate(true)


## Writes the whole learnset (the project's replaces Tessera's whole). Level up is kept in its order,
## so an entry keeps its index while its level is being changed; the page shows it sorted.
func write_learnset(lists: Dictionary) -> void:
	set_field("learnset", lists)


## Adds a move learnt at `level` (level up) or to a list ("tm", "egg", "tutor").
func add_move(kind: String, move_id: String, level: int = 1) -> void:
	var lists: Dictionary = learnset()
	var entries: Array = lists.get(kind, []) as Array
	if kind == "levelup":
		entries.append([level, move_id])
	elif not entries.has(move_id):
		entries.append(move_id)
		entries.sort()
	lists[kind] = entries
	write_learnset(lists)


## Removes the entry at `index` of a learnset list.
func remove_move(kind: String, index: int) -> void:
	var lists: Dictionary = learnset()
	var entries: Array = lists.get(kind, []) as Array
	if index >= 0 and index < entries.size():
		entries.remove_at(index)
	lists[kind] = entries
	write_learnset(lists)


## Changes the level or the move of a level-up entry.
func set_levelup(index: int, level: int, move_id: String) -> void:
	var lists: Dictionary = learnset()
	var entries: Array = lists.get("levelup", []) as Array
	if index >= 0 and index < entries.size():
		entries[index] = [level, move_id]
	lists["levelup"] = entries
	write_learnset(lists)


## The species the shown one evolves into (the project's list, else Tessera's).
func evolutions() -> PackedStringArray:
	return PackedStringArray(TSpeciesFiles.value(project_dir, species_name, "evos") as Array)


## Makes the shown species evolve into `into` (by level `DEFAULT_EVO_LEVEL` unless it had a way).
func add_evolution(into: String) -> void:
	var evos: PackedStringArray = evolutions()
	if into.is_empty() or into == species_name or evos.has(into):
		return
	evos.append(into)
	set_field("evos", Array(evos))
	TSpeciesFiles.set_field(project_dir, into, "prevo", species_name)
	if str(TSpeciesFiles.value(project_dir, into, "evo_type")).is_empty() and int(TSpeciesFiles.value(project_dir, into, "evo_level")) <= 0:
		TSpeciesFiles.set_field(project_dir, into, "evo_level", DEFAULT_EVO_LEVEL)
	_mark_listed(into)


## Stops the shown species evolving into `into`: one it evolved into in Tessera no longer evolves
## from it; one the project added gets back how it evolved in Tessera.
func remove_evolution(into: String) -> void:
	var evos: PackedStringArray = evolutions()
	if evos.has(into):
		evos.remove_at(evos.find(into))
	set_field("evos", Array(evos))
	if str(TSpeciesFiles.original_value(into, "prevo")) != species_name:
		TSpeciesFiles.restore(project_dir, into, EVOLUTION_KEYS)
	elif str(TSpeciesFiles.value(project_dir, into, "prevo")) == species_name:
		TSpeciesFiles.set_field(project_dir, into, "prevo", "")
	_mark_listed(into)


## Sets how `into` evolves from the shown species (written on `into`, as the Dex keeps it).
func set_evolution_field(into: String, key: String, p_value: Variant) -> void:
	TSpeciesFiles.set_field(project_dir, into, key, p_value)
	_mark_listed(into)
	changed.emit(into)


func _build_moves() -> void:
	var base: String = base_of(species_name)
	if base != species_name and TSpeciesFiles.is_battle_only(project_dir, species_name):
		var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
		box.add_child(_title(&"info", "APP_CREATURES_MOVES_BATTLE_FORM"))
		var hint: Label = TUi.wrapped_label(tr("APP_CREATURES_MOVES_BATTLE_FORM_HINT").format({"species": base}), TTokens.SECONDARY_TEXT)
		hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		box.add_child(hint)
		var go: Button = TUi.button(tr("APP_CREATURES_OPEN_BASE").format({"species": base}), TTokens.SECONDARY_BUTTON, &"chevron_right")
		go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		go.pressed.connect(func() -> void: show_species(base))
		box.add_child(go)
		_sheet.add_child(_card(box, TTokens.SPACE_M))
		return
	if base != species_name and TSpeciesFiles.inherits_learnset(project_dir, species_name):
		var inherited: Label = TUi.wrapped_label(tr("APP_CREATURES_MOVES_INHERITED").format({"species": base}), TTokens.CAPTION)
		inherited.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_sheet.add_child(inherited)
	var lists: Dictionary = learnset()
	var levelup_box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	levelup_box.add_child(_section_head(&"chart", "APP_CREATURES_MOVES_LEVEL", "levelup"))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_S)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_XS)
	var levelup: Array = lists.get("levelup", []) as Array
	var order: Array[int] = []
	for i: int in levelup.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		var first: Array = levelup[a] as Array
		var second: Array = levelup[b] as Array
		return int(first[0]) < int(second[0]) or (int(first[0]) == int(second[0]) and a < b))
	for i: int in order:
		var entry: Array = levelup[i] as Array
		var level: SpinBox = _spin(0, 100, 1, float(entry[0]), func(_v: float) -> void: pass)
		level.prefix = tr("APP_CREATURES_LEVEL_SHORT")
		level.custom_minimum_size = Vector2(110, 0)
		var move_button: Button = _picker_button(TTrainersPanel.move_name(str(entry[1])), "APP_CREATURES_NONE")
		move_button.custom_minimum_size = Vector2(240, 0)
		level.value_changed.connect(func(v: float) -> void: set_levelup(i, int(v), str((learnset()["levelup"] as Array)[i][1])))
		level.get_line_edit().focus_exited.connect(func() -> void: _build_sheet.call_deferred())
		move_button.pressed.connect(func() -> void:
			_open_picker(move_button, TTrainersPanel.move_list(), func(chosen: String) -> void:
				if not chosen.is_empty():
					set_levelup(i, int(level.value), TTrainersPanel.move_id_of(chosen))
					_build_sheet()))
		grid.add_child(level)
		grid.add_child(move_button)
		grid.add_child(_remove_button(func() -> void:
			remove_move("levelup", i)
			_build_sheet()))
	levelup_box.add_child(grid)
	levelup_box.add_child(_add_move_button("levelup"))
	_sheet.add_child(_card(levelup_box, TTokens.SPACE_M))
	for kind: Array in [["tm", "APP_CREATURES_MOVES_TM", &"database"], ["egg", "APP_CREATURES_MOVES_EGG", &"pokeball"], ["tutor", "APP_CREATURES_MOVES_TUTOR", &"star"]]:
		var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
		var moves: Array = lists.get(str(kind[0]), []) as Array
		var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
		head.add_child(_title(kind[2] as StringName, str(kind[1])))
		var count: Label = TUi.label(str(moves.size()), TTokens.CAPTION)
		count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		head.add_child(count)
		var gap: Control = Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(gap)
		head.add_child(_api_button(str(kind[0])))
		box.add_child(head)
		var flow: HFlowContainer = HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", TTokens.SPACE_XS)
		flow.add_theme_constant_override("v_separation", TTokens.SPACE_XS)
		for i: int in moves.size():
			var chip: Button = TUi.button(TTrainersPanel.move_name(str(moves[i])), TTokens.SECONDARY_BUTTON, &"close")
			chip.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			chip.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			chip.tooltip_text = "APP_CREATURES_REMOVE_MOVE"
			var kind_id: String = str(kind[0])
			chip.pressed.connect(func() -> void:
				remove_move(kind_id, i)
				_build_sheet())
			flow.add_child(chip)
		box.add_child(flow)
		box.add_child(_add_move_button(str(kind[0])))
		_sheet.add_child(_card(box, TTokens.SPACE_M))


func _add_move_button(kind: String) -> Button:
	var add: Button = TUi.button("APP_CREATURES_ADD_MOVE", TTokens.SECONDARY_BUTTON, &"plus")
	add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add.pressed.connect(func() -> void:
		_open_picker(add, TTrainersPanel.move_list(), func(chosen: String) -> void:
			if not chosen.is_empty():
				add_move(kind, TTrainersPanel.move_id_of(chosen))
				_build_sheet()))
	return add


func _build_evolution() -> void:
	var from_box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	from_box.add_child(_title(&"back", "APP_CREATURES_EVOLVES_FROM"))
	var prevo: String = str(TSpeciesFiles.value(project_dir, species_name, "prevo"))
	var from_row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	if not prevo.is_empty():
		from_row.add_child(_species_mark(prevo))
	var from_label: Label = TUi.label(prevo if not prevo.is_empty() else tr("APP_CREATURES_EVOLVES_FROM_NONE"), TTokens.BODY_STRONG if not prevo.is_empty() else TTokens.CAPTION)
	from_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	from_row.add_child(from_label)
	if not prevo.is_empty():
		var go: Button = TUi.button("APP_CREATURES_OPEN", TTokens.SECONDARY_BUTTON, &"chevron_right")
		go.pressed.connect(func() -> void: show_species(prevo))
		from_row.add_child(go)
	from_box.add_child(from_row)
	_sheet.add_child(_card(from_box, TTokens.SPACE_M))
	var into_box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	into_box.add_child(_title(&"chevron_right", "APP_CREATURES_EVOLVES_INTO"))
	var evos: PackedStringArray = evolutions()
	if evos.is_empty():
		into_box.add_child(TUi.label("APP_CREATURES_EVOLVES_INTO_NONE", TTokens.CAPTION))
	for into: String in evos:
		into_box.add_child(_evolution_row(into))
	var add: Button = TUi.button("APP_CREATURES_ADD_EVOLUTION", TTokens.SECONDARY_BUTTON, &"plus")
	add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add.pressed.connect(func() -> void:
		_open_picker(add, PackedStringArray(), func(chosen: String) -> void:
			if not chosen.is_empty():
				add_evolution(chosen)
				_build_sheet(), func(shown: String) -> Texture2D: return TSpeciesArt.menu_icon(project_dir, shown, ICON)))
	into_box.add_child(add)
	_sheet.add_child(_card(into_box, TTokens.SPACE_M))


func _evolution_row(into: String) -> Control:
	var row: HFlowContainer = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	row.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	var who: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	who.custom_minimum_size = Vector2(180, 0)
	who.add_child(_species_mark(into))
	var name_label: Label = TUi.label(into, TTokens.BODY_STRONG)
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	who.add_child(name_label)
	row.add_child(who)
	var method: String = str(TSpeciesFiles.value(project_dir, into, "evo_type"))
	var methods: OptionButton = OptionButton.new()
	methods.fit_to_longest_item = false
	methods.custom_minimum_size = Vector2(190, 0)
	var chosen_method: int = EVO_METHODS.size() - 1
	for i: int in EVO_METHODS.size():
		methods.add_item(tr(str(EVO_METHODS[i][1])))
		if str(EVO_METHODS[i][0]) == method:
			chosen_method = i
	methods.select(chosen_method)
	methods.item_selected.connect(func(i: int) -> void:
		var kind: String = str(EVO_METHODS[i][0])
		set_evolution_field(into, "evo_type", kind)
		if kind.is_empty() and int(TSpeciesFiles.value(project_dir, into, "evo_level")) <= 0:
			set_evolution_field(into, "evo_level", DEFAULT_EVO_LEVEL)
		_build_sheet())
	row.add_child(methods)
	match method:
		"":
			var level: SpinBox = _spin(1, 100, 1, float(maxi(1, int(TSpeciesFiles.value(project_dir, into, "evo_level")))), func(v: float) -> void:
				set_evolution_field(into, "evo_level", int(v)))
			level.prefix = tr("APP_CREATURES_LEVEL_SHORT")
			level.custom_minimum_size = Vector2(110, 0)
			row.add_child(level)
		"levelHold", "useItem", "trade":
			var item: String = BattleUtils.to_id(str(TSpeciesFiles.value(project_dir, into, "evo_item")))
			var item_button: Button = _picker_button(item, "APP_CREATURES_NO_ITEM")
			item_button.icon = TBw2EventPanel.item_icon(item)
			item_button.custom_minimum_size = Vector2(220, 0)
			item_button.pressed.connect(func() -> void:
				_open_picker(item_button, TBw2EventPanel.item_ids(), func(chosen: String) -> void:
					set_evolution_field(into, "evo_item", chosen)
					_build_sheet(), TBw2EventPanel.item_icon))
			row.add_child(item_button)
		"levelMove":
			var move: String = str(TSpeciesFiles.value(project_dir, into, "evo_move"))
			var move_button: Button = _picker_button(TTrainersPanel.move_name(BattleUtils.to_id(move)), "APP_CREATURES_NONE")
			move_button.custom_minimum_size = Vector2(220, 0)
			move_button.pressed.connect(func() -> void:
				_open_picker(move_button, TTrainersPanel.move_list(), func(chosen: String) -> void:
					set_evolution_field(into, "evo_move", chosen)
					_build_sheet()))
			row.add_child(move_button)
	var condition: String = str(TSpeciesFiles.value(project_dir, into, "evo_condition"))
	var times: OptionButton = OptionButton.new()
	times.fit_to_longest_item = false
	times.custom_minimum_size = Vector2(150, 0)
	var chosen_time: int = -1
	for i: int in EVO_TIMES.size():
		times.add_item(tr(str(EVO_TIMES[i][1])))
		if str(EVO_TIMES[i][0]) == condition:
			chosen_time = i
	if chosen_time < 0:
		times.add_item(condition)
		chosen_time = times.item_count - 1
	times.select(chosen_time)
	times.item_selected.connect(func(i: int) -> void:
		if i < EVO_TIMES.size():
			set_evolution_field(into, "evo_condition", str(EVO_TIMES[i][0])))
	row.add_child(times)
	row.add_child(_region_picker(into))
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var go: Button = TUi.button("APP_CREATURES_OPEN", TTokens.SECONDARY_BUTTON, &"chevron_right")
	go.pressed.connect(func() -> void: show_species(into))
	row.add_child(go)
	row.add_child(_remove_button(func() -> void:
		remove_evolution(into)
		_build_sheet()))
	var card: PanelContainer = _card(row, TTokens.SPACE_S)
	return card


## Where an evolution happens: any region, or only on maps of a region that evolves that region's
## forms (`TBw2Evolution.REGIONAL_FORMS`; the region's Regional evolutions field, Regions module).
func _region_picker(into: String) -> OptionButton:
	var region: String = str(TSpeciesFiles.value(project_dir, into, "evo_region"))
	var regions: OptionButton = OptionButton.new()
	regions.fit_to_longest_item = false
	regions.custom_minimum_size = Vector2(170, 0)
	regions.tooltip_text = "APP_CREATURES_EVO_REGION_HINT"
	regions.add_item(tr("APP_CREATURES_EVO_ANY_REGION"))
	var values: PackedStringArray = PackedStringArray([""])
	for region_name: String in TBw2Evolution.REGIONAL_FORMS:
		regions.add_item(tr("APP_CREATURES_EVO_IN_REGION").format({"region": region_name}))
		values.append(region_name)
	if not values.has(region):
		regions.add_item(tr("APP_CREATURES_EVO_IN_REGION").format({"region": region}))
		values.append(region)
	regions.select(values.find(region))
	regions.item_selected.connect(func(i: int) -> void: set_evolution_field(into, "evo_region", values[i]))
	return regions


func _species_mark(shown: String) -> TextureRect:
	var mark: TextureRect = TextureRect.new()
	mark.texture = TSpeciesArt.menu_icon(project_dir, shown, ICON)
	mark.custom_minimum_size = Vector2(ICON, ICON)
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	return mark


func _remove_button(then: Callable) -> Button:
	var remove: Button = Button.new()
	remove.icon = TIcons.texture(&"trash", 16)
	remove.flat = true
	remove.tooltip_text = "APP_CREATURES_REMOVE"
	remove.pressed.connect(then)
	return remove


## The types a species can have, by name.
static func type_names() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for type: BattleType in BattleDex.get_all_types():
		if type != null and not type.name.is_empty() and type.name not in ["Stellar", "???"]:
			out.append(type.name)
	out.sort()
	return out


## Every ability's name, sorted (read once).
static func ability_list() -> PackedStringArray:
	if _ability_names.is_empty():
		for id: String in BattleDex.get_all_ids("abilities"):
			var ability: BattleAbility = BattleDex.get_ability(id)
			if ability != null and not ability.name.is_empty():
				_ability_names[id] = ability.name
				_ability_ids[ability.name] = id
	var names: PackedStringArray = PackedStringArray(_ability_names.values())
	names.sort()
	return names


static func ability_name(id: String) -> String:
	if id.is_empty():
		return ""
	var ability: BattleAbility = BattleDex.get_ability(id)
	return ability.name if ability != null else id


static func ability_id_of(shown: String) -> String:
	ability_list()
	return _ability_ids.get(shown, BattleUtils.to_id(shown))


## Brings the chosen species into view once the list has its size.
func _scroll_to_selected() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if is_instance_valid(list):
		list.ensure_current_is_visible()


func _item_text(name_shown: String, num: int) -> String:
	var data: Dictionary = TSpeciesFiles.read(project_dir, name_shown)
	var changed_mark: String = ("  " + tr("APP_CREATURES_OWN_MARK")) if bool(data.get("new", false)) else ("  •" if not data.is_empty() else "")
	return "#%03d  %s%s" % [num, name_shown, changed_mark]


func _mark_listed(name_shown: String) -> void:
	var at: int = _listed.find(name_shown)
	if at >= 0 and at < list.item_count:
		list.set_item_text(at, _item_text(name_shown, number_of(name_shown)))


func _icon(name_shown: String) -> Texture2D:
	return _icons.get(name_shown)


func _load_icons() -> void:
	var listed: PackedStringArray = _listed
	if not is_inside_tree():
		await tree_entered
	for i: int in mini(listed.size(), list.item_count):
		if not is_instance_valid(self) or listed != _listed:
			return
		if not _icons.has(_listed[i]):
			_icons[_listed[i]] = TSpeciesArt.menu_icon(project_dir, _listed[i], ICON)
		list.set_item_icon(i, _icons[_listed[i]])
		if i % 40 == 39:
			if not is_inside_tree():
				return
			await get_tree().process_frame


func _open_picker(from: Control, names: PackedStringArray, then: Callable, icon_of: Callable = Callable()) -> void:
	if _picker != null:
		_picker.queue_free()
	_picker = TSpeciesPicker.new(project_dir, names, icon_of if icon_of.is_valid() else func(_shown: String) -> Texture2D: return null)
	_picker.chosen.connect(then)
	add_child(_picker)
	_picker.open_at(from)


func _picker_button(value: String, empty_key: String) -> Button:
	var button: Button = Button.new()
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.text = value if not value.is_empty() else tr(empty_key)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if value.is_empty():
		button.modulate = Color(1, 1, 1, 0.7)
	var arrow: TextureRect = TextureRect.new()
	arrow.texture = TIcons.texture(&"chevron_down", 16)
	arrow.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	arrow.offset_left = -28
	button.add_child(arrow)
	return button


func _spin(low: float, high: float, step: float, value: float, on_change: Callable) -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.step = step
	spin.value = value
	spin.value_changed.connect(on_change)
	return spin


func _title(icon: StringName, key: String) -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	row.add_child(_mark(icon))
	row.add_child(TUi.label(key, TTokens.CARD_TITLE))
	return row


func _mark(icon: StringName) -> TextureRect:
	var mark: TextureRect = TextureRect.new()
	mark.texture = TIcons.texture(icon)
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	return mark


func _card(content: Control, padding: int = TTokens.SPACE_S) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = TTokens.CARD_FLUSH
	var inner: MarginContainer = TUi.margin(padding)
	card.add_child(inner)
	inner.add_child(content)
	return card
