class_name TBw2ChallengeScreen
extends TGameScreen
## The rules of a new game (Nuzlocke, randomizer, level caps), chosen before it starts.
## With `modes`, the screen first asks for one of them (Normal, Nuzlocke, Randomlocke: one
## `mode_cards` card each, in `mode_step`); choosing one sets its switches and shows the tabs of its
## sections. Without `modes` the tabs of `sections` show at once.
## The rules: one tab per flag section, one row (`row_scene`) per rule of the tab, the rule's text under
## the cursor and a summary of every tab. Up and down move the cursor, left and right change the tab,
## the confirm button changes the rule's value (a switch turns over, a choice or a number goes to its
## next value: a number's `presets` when it has them), cancel goes back to the modes (or to
## `back_screen`), and the pause button (Start) asks in `confirm` whether to begin (without it, begins):
## every screen closes and `next_screen` opens (the game's opening).
## With `heading_scene` the rules of every section shown are one list instead of tabs, each section
## under its heading, in `rows_scroll` when it is longer than the screen.
## By mouse and touch: a mouse over a card, a row or one of the dialog's answers selects it, and a
## click chooses it; a finger's first tap selects and the second chooses (a card its mode, a row its
## next value, an answer the answer). A tab shows its section; the action buttons do what A, B and
## Start do.
## A game makes it its New Game step by naming its id in `tessera/game/start` (after `TSave.new_game`,
## so the values chosen are the new save's). The design is the scene's; the script fills the nodes it
## is given and skips the ones left empty.

enum Step { MODE, RULES, CONFIRM }

## The flag sections shown, one per tab, in order, when there are no `modes`.
@export var sections: PackedStringArray = ["BW2_FLAGS_SECTION_NUZLOCKE", "BW2_FLAGS_SECTION_RANDOMIZER", "BW2_FLAGS_SECTION_LEVEL_CAP"]
## Flags of those sections left out (values the game sets as it goes).
@export var hidden_flags: PackedStringArray = ["VAR_LEVEL_CAP", "VAR_RANDOMIZER_SEED"]
## The tabs, one per section in order (scenes placed in the screen's scene); a tab past the sections
## is hidden.
@export var tabs: Array[TBw2ChallengeTab] = []
## Where the rows go; what it holds in the scene (sample rows) is removed when the screen opens.
@export var rows: Container
@export var row_scene: PackedScene
## One list with a heading per section (`TBw2ChallengeHeading`) instead of the tabs. Optional.
@export var heading_scene: PackedScene
## Scrolls `rows` so the row under the cursor is seen. Optional.
@export var rows_scroll: ScrollContainer
@export var heading_label: Label
@export var info_label: Label
@export var summary_label: Label
@export var on_key: String = "KURONIA_CHALLENGE_ON"
@export var off_key: String = "KURONIA_CHALLENGE_OFF"
## A number flag shown with a text at 0 (the randomizer's Pokédex limit: every species).
@export var zero_keys: Dictionary[String, String] = {"VAR_RANDOMIZER_MAX_DEX": "BW2_CHALLENGE_ALL_SPECIES"}
@export var summary_on_key: String = "BW2_CHALLENGE_SUMMARY_ON"
@export var summary_off_key: String = "BW2_CHALLENGE_SUMMARY_OFF"
## A section on whose other rules are not switches (the level cap).
@export var summary_on_only_key: String = "BW2_CHALLENGE_SUMMARY_ON_ONLY"
@export var next_screen: StringName = &"bw2_intro"
@export var back_screen: StringName = &"title"
@export_group("Modes")
## The modes asked for first. Empty: no first step.
@export var modes: Array[TBw2ChallengeMode] = []
## Shown only while the mode is being chosen (the cards and what goes with them).
@export var mode_step: CanvasItem
## The cards, one per mode in order; a card past the modes is hidden.
@export var mode_cards: Array[TBw2ChallengeModeCard] = []
## Shown only while the rules are being set (the tabs, the rows, the rule's text).
@export var rules_parts: Array[CanvasItem] = []
## Shows the name of the mode chosen while its rules are set.
@export var mode_label: Label
@export_group("Buttons")
## Touch buttons that do what A (change a value; choose a mode), B and Start do.
@export var change_button: BaseButton
@export var back_button: BaseButton
## Shown only while the rules are set.
@export var begin_button: BaseButton
## Shows what A does: `change_key` on the rules, `choose_key` on the modes.
@export var change_label: Label
@export var change_key: String = "KURONIA_CHALLENGE_HINT_CHANGE"
@export var choose_key: String = "KURONIA_CHALLENGE_HINT_CHOOSE"
## Asked before the game begins. Without it Start begins at once.
@export var confirm: TBw2ChallengeConfirm
@export_group("Sounds")
## Played when the cursor moves (rows, tabs, cards, answers).
@export var move_sound: AudioStream
## Played when a rule's value changes.
@export var change_sound: AudioStream
## Played when a mode is chosen and when the game begins.
@export var choose_sound: AudioStream
## Played when cancel goes back (to the modes, to `back_screen`) and when the question is answered no.
@export var cancel_sound: AudioStream
## Played when the question before beginning opens.
@export var confirm_sound: AudioStream
@export_group("")

var step: Step = Step.RULES
var tab: int = 0
var cursor: int = 0
var row_nodes: Array[TBw2ChallengeRow] = []
## The sections shown now: the chosen mode's, or `sections`.
var active_sections: PackedStringArray = []
## The mode chosen, null before one is (or without `modes`).
var mode: TBw2ChallengeMode = null
var mode_cursor: int = 0


func _opened() -> void:
	for i: int in tabs.size():
		if tabs[i] != null and not tabs[i].chosen.is_connected(_on_tab_chosen):
			tabs[i].chosen.connect(_on_tab_chosen)
	for card: TBw2ChallengeModeCard in mode_cards:
		if card != null and not card.chosen.is_connected(_on_card_chosen):
			card.chosen.connect(_on_card_chosen)
		if card != null and not card.hovered.is_connected(_on_card_hovered):
			card.hovered.connect(_on_card_hovered)
	var pairs: Array[Array] = [[change_button, _on_change_button], [back_button, _on_back_button], [begin_button, _on_begin_button]]
	for pair: Array in pairs:
		var button: BaseButton = pair[0] as BaseButton
		if button != null and not button.pressed.is_connected(pair[1] as Callable):
			button.pressed.connect(pair[1] as Callable)
	if confirm != null:
		confirm.visible = false
		if not confirm.answered.is_connected(_on_answered):
			confirm.answered.connect(_on_answered)
		if not confirm.cursor_moved.is_connected(_on_confirm_cursor_moved):
			confirm.cursor_moved.connect(_on_confirm_cursor_moved)
	if modes.is_empty():
		active_sections = sections
		_show_step(Step.RULES)
		show_tab(0)
	else:
		show_modes()


func _action(action_name: StringName) -> bool:
	match step:
		Step.MODE:
			return _mode_action(action_name)
		Step.CONFIRM:
			return _confirm_action(action_name)
	match action_name:
		&"move_up":
			move_cursor(-1)
		&"move_down":
			move_cursor(1)
		&"move_left":
			change_tab(-1)
		&"move_right":
			change_tab(1)
		&"interact":
			change_value()
		&"cancel":
			go_back()
		&"pause", &"menu":
			ask_begin()
		_:
			return super._action(action_name)
	return true


func _mode_action(action_name: StringName) -> bool:
	match action_name:
		&"move_up", &"move_left":
			move_mode_cursor(-1)
		&"move_down", &"move_right":
			move_mode_cursor(1)
		&"interact", &"pause":
			choose_mode(mode_cursor)
		&"cancel":
			go_back()
		_:
			return super._action(action_name)
	return true


func _confirm_action(action_name: StringName) -> bool:
	match action_name:
		&"move_up", &"move_down", &"move_left", &"move_right":
			confirm.set_cursor(not confirm.on_yes)
			_play(move_sound)
		&"interact":
			answer(confirm.on_yes)
		&"cancel":
			answer(false)
		&"pause":
			answer(true)
	return true


## The first step: the modes, the cursor on the one chosen last.
func show_modes() -> void:
	_show_step(Step.MODE)
	for i: int in mode_cards.size():
		var card: TBw2ChallengeModeCard = mode_cards[i]
		if card == null:
			continue
		card.visible = i < modes.size()
		if i < modes.size():
			card.show_mode(modes[i])
	var at: int = modes.find(mode)
	select_mode(at if at >= 0 else mode_cursor)


func select_mode(index: int) -> void:
	mode_cursor = clampi(index, 0, maxi(0, modes.size() - 1))
	for i: int in mode_cards.size():
		if mode_cards[i] != null:
			mode_cards[i].set_selected(i == mode_cursor)


func move_mode_cursor(step_by: int) -> void:
	if modes.size() < 2:
		return
	select_mode(posmod(mode_cursor + step_by, modes.size()))
	_play(move_sound)


## Chooses the mode at `index`: sets its switches and shows its rules (or asks to begin when it has
## none).
func choose_mode(index: int) -> void:
	if index < 0 or index >= modes.size():
		return
	select_mode(index)
	mode = modes[index]
	mode.apply()
	active_sections = mode.sections
	_play(choose_sound)
	if mode_label != null:
		mode_label.text = mode.title_key
	if active_sections.is_empty():
		ask_begin()
		return
	_show_step(Step.RULES)
	show_tab(0)


## The rules of `section` that are shown as rows.
func rules_of(section: String) -> Array[TGameFlags.Definition]:
	var list: Array[TGameFlags.Definition] = []
	for item: TGameFlags.Definition in _section_flags(section):
		if mode == null or not mode.sets(String(item.name)):
			list.append(item)
	return list


func _section_flags(section: String) -> Array[TGameFlags.Definition]:
	var list: Array[TGameFlags.Definition] = []
	for item: TGameFlags.Definition in TGameFlags.in_section(section):
		if not hidden_flags.has(String(item.name)):
			list.append(item)
	return list


func show_tab(index: int) -> void:
	if active_sections.is_empty():
		return
	tab = 0 if heading_scene != null else clampi(index, 0, active_sections.size() - 1)
	cursor = 0
	for i: int in tabs.size():
		var tab_node: TBw2ChallengeTab = tabs[i]
		if tab_node == null:
			continue
		tab_node.visible = heading_scene == null and i < active_sections.size()
		if i < active_sections.size():
			tab_node.show_section(tr(active_sections[i]))
		tab_node.set_selected(i == tab)
	_build_rows()
	refresh()


## The next (1) or previous (-1) tab, with its sound.
func change_tab(direction: int) -> void:
	if active_sections.size() < 2 or heading_scene != null:
		return
	show_tab(posmod(tab + direction, active_sections.size()))
	_play(move_sound)


func _build_rows() -> void:
	row_nodes.clear()
	if rows == null:
		return
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	if row_scene == null:
		return
	var listed: PackedStringArray = active_sections if heading_scene != null else PackedStringArray([active_sections[tab]])
	for section: String in listed:
		var section_rules: Array[TGameFlags.Definition] = rules_of(section)
		if section_rules.is_empty():
			continue
		if heading_scene != null:
			var heading: TBw2ChallengeHeading = heading_scene.instantiate() as TBw2ChallengeHeading
			if heading != null:
				rows.add_child(heading)
				heading.show_section(tr(section))
		for item: TGameFlags.Definition in section_rules:
			var row: TBw2ChallengeRow = row_scene.instantiate() as TBw2ChallengeRow
			if row == null:
				continue
			row.flag_name = item.name
			rows.add_child(row)
			row.chosen.connect(_on_row_chosen)
			row.hovered.connect(_on_row_hovered)
			row_nodes.append(row)
	if rows_scroll != null:
		rows_scroll.scroll_vertical = 0


## Shows every value, the cursor, the rule's text and the summary again.
func refresh() -> void:
	var list: Array[TGameFlags.Definition] = _shown_rules()
	for i: int in mini(row_nodes.size(), list.size()):
		var state: int = -1
		if list[i].kind == TGameFlags.Kind.SWITCH:
			state = 1 if TGameFlags.flag(list[i].name) else 0
		row_nodes[i].show_rule(tr(list[i].label_key), value_text(list[i]), state)
		row_nodes[i].set_selected(i == cursor)
	var current: TGameFlags.Definition = list[cursor] if cursor < list.size() else null
	if heading_label != null:
		heading_label.text = tr(current.label_key) if current != null else ""
	if info_label != null:
		info_label.text = tr(current.description_key) if current != null and not current.description_key.is_empty() else ""
	if summary_label != null:
		summary_label.text = summary()
	if rows_scroll != null and cursor < row_nodes.size():
		rows_scroll.ensure_control_visible.call_deferred(row_nodes[cursor])


func _shown_rules() -> Array[TGameFlags.Definition]:
	if active_sections.is_empty() or tab >= active_sections.size():
		return []
	if heading_scene == null:
		return rules_of(active_sections[tab])
	var list: Array[TGameFlags.Definition] = []
	for section: String in active_sections:
		list.append_array(rules_of(section))
	return list


func value_text(item: TGameFlags.Definition) -> String:
	var shown: Variant = TGameFlags.value(item.name, item.kind)
	if item.kind == TGameFlags.Kind.SWITCH:
		return tr(on_key if bool(shown) else off_key)
	if item.kind == TGameFlags.Kind.NUMBER and int(shown) == 0 and zero_keys.has(String(item.name)):
		return tr(zero_keys[String(item.name)])
	return TGameFlags.format_value(item, shown)


## One line per section shown: off, on, or how many of its rules are on.
func summary() -> String:
	var lines: PackedStringArray = PackedStringArray()
	for section: String in active_sections:
		var list: Array[TGameFlags.Definition] = _section_flags(section)
		if list.is_empty():
			continue
		var switch: TGameFlags.Definition = list[0]
		if switch.kind == TGameFlags.Kind.SWITCH and not TGameFlags.flag(switch.name):
			lines.append(tr(summary_off_key).format({"section": tr(section)}))
			continue
		var on: int = 0
		var total: int = 0
		for i: int in range(1, list.size()):
			if list[i].kind == TGameFlags.Kind.SWITCH:
				total += 1
				on += 1 if TGameFlags.flag(list[i].name) else 0
		var key: String = summary_on_key if total > 0 else summary_on_only_key
		lines.append(tr(key).format({"section": tr(section), "on": on, "total": total}))
	return "\n".join(lines)


func move_cursor(step_by: int) -> void:
	if row_nodes.is_empty():
		return
	cursor = posmod(cursor + step_by, row_nodes.size())
	_play(move_sound)
	refresh()


## The rule under the cursor goes to its next value.
func change_value() -> void:
	var list: Array[TGameFlags.Definition] = _shown_rules()
	if cursor >= list.size():
		return
	var item: TGameFlags.Definition = list[cursor]
	TGameFlags.set_value(item.name, next_value(item), item.kind)
	_play(change_sound)
	refresh()


static func next_value(item: TGameFlags.Definition) -> Variant:
	var current: Variant = TGameFlags.value(item.name, item.kind)
	match item.kind:
		TGameFlags.Kind.SWITCH:
			return not bool(current)
		TGameFlags.Kind.CHOICE:
			var values: Array[int] = []
			for choice: TGameFlags.Choice in item.choices:
				values.append(choice.value)
			var at: int = values.find(int(current))
			return values[(at + 1) % values.size()] if not values.is_empty() else current
		TGameFlags.Kind.NUMBER:
			if not item.presets.is_empty():
				var at: int = item.presets.find(int(current))
				return item.presets[(at + 1) % item.presets.size()]
			var stepped: int = int(current) + item.step
			return item.min_value if stepped > item.max_value else stepped
	return current


## Cancel on the rules: back to the modes, or, without modes (or on them), to `back_screen`.
func go_back() -> void:
	_play(cancel_sound)
	if step == Step.RULES and not modes.is_empty():
		show_modes()
		return
	var tree: SceneTree = get_tree()
	TGameScreens.close_all()
	if TGameScreens.has(back_screen):
		TGameScreens.open(tree, back_screen)


## Start on the rules: asks in `confirm`, the cursor on beginning; without it, begins.
func ask_begin() -> void:
	if confirm == null:
		begin()
		return
	var shown: String = tr(mode.title_key) if mode != null else ""
	confirm.show_choice(shown, summary())
	confirm.set_cursor(true)
	_show_step(Step.CONFIRM)
	_play(confirm_sound)


## The answer to `confirm`: begins, or goes back to where Start was pressed.
func answer(begin_now: bool) -> void:
	if step != Step.CONFIRM:
		return
	if begin_now:
		_play(choose_sound)
		begin()
		return
	_play(cancel_sound)
	if active_sections.is_empty() and not modes.is_empty():
		show_modes()
	else:
		_show_step(Step.RULES)


## Starts the game with the rules chosen.
func begin() -> void:
	var tree: SceneTree = get_tree()
	TGameScreens.close_all()
	if TGameScreens.has(next_screen):
		TGameScreens.open(tree, next_screen)


func _show_step(value: Step) -> void:
	step = value
	var rules_shown: bool = value == Step.RULES or (value == Step.CONFIRM and not active_sections.is_empty())
	if mode_step != null:
		mode_step.visible = not rules_shown
	for part: CanvasItem in rules_parts:
		if part != null:
			part.visible = rules_shown
	if mode_label != null:
		mode_label.visible = rules_shown and mode != null
	if begin_button != null:
		begin_button.visible = rules_shown
	if change_label != null:
		change_label.text = change_key if rules_shown else choose_key
	if confirm != null:
		confirm.visible = value == Step.CONFIRM


func _on_row_chosen(row: TBw2ChallengeRow) -> void:
	if step != Step.RULES or not is_top():
		return
	var index: int = row_nodes.find(row)
	if index < 0:
		return
	if index == cursor:
		change_value()
		return
	cursor = index
	_play(move_sound)
	refresh()


func _on_row_hovered(row: TBw2ChallengeRow) -> void:
	var index: int = row_nodes.find(row)
	if step != Step.RULES or not is_top() or index < 0 or index == cursor:
		return
	cursor = index
	_play(move_sound)
	refresh()


func _on_tab_chosen(tab_node: TBw2ChallengeTab) -> void:
	var index: int = tabs.find(tab_node)
	if step != Step.RULES or not is_top() or index < 0 or index == tab:
		return
	show_tab(index)
	_play(move_sound)


func _on_card_chosen(card: TBw2ChallengeModeCard) -> void:
	var index: int = mode_cards.find(card)
	if step != Step.MODE or not is_top() or index < 0:
		return
	if index == mode_cursor:
		choose_mode(index)
		return
	select_mode(index)
	_play(move_sound)


func _on_card_hovered(card: TBw2ChallengeModeCard) -> void:
	var index: int = mode_cards.find(card)
	if step != Step.MODE or not is_top() or index < 0 or index == mode_cursor:
		return
	select_mode(index)
	_play(move_sound)


func _on_change_button() -> void:
	if not is_top():
		return
	if step == Step.MODE:
		choose_mode(mode_cursor)
	elif step == Step.RULES:
		change_value()


func _on_back_button() -> void:
	if not is_top():
		return
	if step == Step.CONFIRM:
		answer(false)
	else:
		go_back()


func _on_begin_button() -> void:
	if step == Step.RULES and is_top():
		ask_begin()


func _on_answered(begin_now: bool) -> void:
	if is_top():
		answer(begin_now)


func _on_confirm_cursor_moved() -> void:
	if step == Step.CONFIRM and is_top():
		_play(move_sound)


func _play(stream: AudioStream) -> void:
	TAudio.play_ui(stream)
