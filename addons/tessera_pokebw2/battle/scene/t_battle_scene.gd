class_name TBattleScene
extends Control
## The battle scene. `bind(client)` connects it to one seat of a battle: events go to the presenter,
## which plays them on the nodes of this scene, and each request opens the menus, which turn the
## player's taps, clicks or pad presses into a Showdown choice sent with `client.choose`. Every
## visible part is a node of `battle_scene.tscn` (or of the sub-scenes it instances); this script
## only shows, hides and fills them.
##
## Bound to a partner seat (two players sharing a doubles side, `client.slots` not empty) it shows
## the whole field but opens the menus only for the slots of the request (`TBattleRequest.slots`),
## passes the partner's slots, shows `BATTLE_WAITING_PARTNER` while the partner still chooses and
## lists the partner's Pokémon in the party menu as not choosable. Each partner on its own machine
## (or its own scene) binds its own client. Both partners on one machine share one scene with
## `bind_partners(client_a, client_b)`: the field is played from `client_a`, and the menus follow
## whichever partner still has to choose (`controller`), one after the other.

signal choice_sent(choice: String)
signal finished(winner: String)
## With `external_actions`, Bag and Run are left to whoever shows the battle: it answers with
## `commit_action(choice)` for the slot being chosen, or `reopen_command()`.
signal bag_requested(slot: int)
## The member chosen with `choose_member` (0: none).
signal member_picked(position: int)
signal run_requested(slot: int)
## The party menu's SUMMARY / CHECK MOVES for the player's Pokémon `ident`; whoever shows the
## battle opens the summary screen on the stats (`moves` false) or moves page.
signal summary_requested(ident: String, moves: bool)
## The party menu's HEAL for the player's Pokémon `ident` (at team `position`, 1-based): whoever
## shows the battle asks for the medicine (`choose_bag_item`) and commits the choice, or calls
## `reopen_party_options(position)` when the player backs out.
signal heal_requested(ident: String, position: int)

## How long a choice waits for the other side before "Waiting for the opponent…" is shown.
const WAITING_DELAY: float = 0.4
## What is sent for a Pokémon held to a move: the engine plays that move whatever is named.
const LOCKED_CHOICE: String = "move 1"
## The reason the on-screen pad is hidden while a battle shows: its menus and messages are touched.
const HIDES_PAD: StringName = &"battle"
## How the command menu's question writes the Pokémon's name (BBCode).
const PROMPT_NAME: String = "[color=#f8e830]%s[/color]"

@export var presenter: TBattlePresenter
## Each side's party balls at the battle's start (`TBattleBallGauge`, B2W2's `btlv_b_gauge.c`):
## the foe trainer's as it challenges, the player's before its first Pokémon comes out.
@export var foe_ball_gauge: TBattleBallGauge
@export var player_ball_gauge: TBattleBallGauge
## The HP boxes stay on screen while a message is read, as in B2W2 (off: they leave for each message).
@export var huds_with_messages: bool = true
## Black 2 / White 2's camera: moves only the `Stage` node; the HUD never moves.
@export var camera: TBattleCamera
@export var message_box: TBattleMessageBox
@export var command_menu: TBattleCommandMenu
@export var move_menu: TBattleMoveMenu
@export var target_menu: TBattleTargetMenu
@export var party_menu: TBattlePartyMenu
## The bag shown inside the battle (optional; without it the game opens its own bag screen).
@export var bag_menu: TBattleBagMenu
## The Pokémon on the field with their stat stages and the active effects (optional).
@export var status_menu: TBattleStatusMenu
## The menus' sounds: the cursor moving to another button, a button chosen, and backing out.
@export var move_sound: AudioStream
@export var choose_sound: AudioStream
@export var cancel_sound: AudioStream
@export var wait_panel: Control
@export var wait_cancel_button: Button
@export var layouts: Array[TBattleLayout] = []
@export var sprite_provider: TBattleSpriteProvider
@export var data: TBattleData
@export var style: TBattleStyle
## Show the Bag command as available (Showdown battles have no items, so it is off by default).
@export var allow_bag: bool = false
## Let the player forfeit with Run.
@export var allow_run: bool = true
## Bag and Run emit `bag_requested` and `run_requested` instead of acting (a wild battle).
@export var external_actions: bool = false
## Choices that cannot be taken back once sent (their slot's part starts with one of these): the
## wait panel offers no Cancel for them.
@export var final_choices: PackedStringArray = PackedStringArray()
## Show "What will … do?" over the command menu (the line is still set, only hidden).
@export var show_command_prompt: bool = false

var client: TBattleClient = null
## The second partner of `bind_partners` (both partners on this machine), else null.
var partner_client: TBattleClient = null
## The client the open request belongs to and the choice goes to: `client` or `partner_client`.
var controller: TBattleClient = null
var layout: TBattleLayout = null
var request: TBattleRequest = null
## Awaited before the menus of a request open, when set (a trainer's line said at the start of the
## player's choice, `TBw2WildBattle._trainer_hint`).
var before_request: Callable = Callable()
var _before_running: bool = false
var ended: bool = false
var winner: String = ""
## Why the battle ended when it was not a normal win (a `BATTLE_END_*` key from the client).
var end_reason: String = ""

var _bar_update_queued: bool = false
var _huds_shown: bool = true
var _menu_was_open: bool = false
var _hold_huds: bool = false
var _info_picking: bool = false
var _member_picking: bool = false
var _menu_frame: int = -1
var _slots: Dictionary[String, TBattleSlot] = {}
var _pending: TBattleRequest = null
var _partner_pending: TBattleRequest = null
var _slot_index: int = 0
var _choices: PackedStringArray = PackedStringArray()
var _mechanics: PackedStringArray = PackedStringArray()
var _picks: Array[int] = []
var _move_index: int = 0
var _move_mechanic: String = ""
var _open_queued: bool = false
var _end_pending: bool = false
var _notice: String = ""
var _waiting_shown: bool = false


func _ready() -> void:
	if status_menu != null:
		status_menu.closed.connect(_on_info)
	for found: Node in find_children("*", "BaseButton", true, false):
		var button: BaseButton = found as BaseButton
		button.focus_entered.connect(_on_button_focused)
		button.pressed.connect(TAudio.play_ui.bind(cancel_sound if button.name == &"Back" else choose_sound))
	if target_menu != null and message_box != null:
		for menu: Control in [command_menu, move_menu, target_menu, party_menu, bag_menu, status_menu]:
			if menu != null:
				menu.visibility_changed.connect(_update_bottom_bar)
		message_box.visibility_changed.connect(_update_bottom_bar)
		message_box.text_changed.connect(_update_bottom_bar)
		_update_bottom_bar()
	if presenter != null:
		presenter.idle.connect(_on_idle)
		presenter.layout_needed.connect(_on_layout_needed)
	if message_box != null:
		message_box.advanced.connect(_on_message_advanced)
	if command_menu != null:
		command_menu.fight_pressed.connect(_on_fight)
		command_menu.bag_pressed.connect(_on_bag)
		command_menu.party_pressed.connect(_on_party)
		command_menu.run_pressed.connect(_on_run)
		command_menu.back_pressed.connect(back)
		command_menu.info_pressed.connect(_on_info)
	if move_menu != null:
		move_menu.move_chosen.connect(_on_move_chosen)
		move_menu.back_pressed.connect(back)
	if target_menu != null:
		target_menu.target_chosen.connect(_on_target_chosen)
		target_menu.back_pressed.connect(back)
	if party_menu != null:
		party_menu.member_chosen.connect(_on_member_chosen)
		party_menu.back_pressed.connect(back)
		party_menu.summary_available = summary_requested.has_connections
		party_menu.summary_requested.connect(_on_summary)
		party_menu.heal_available = heal_requested.has_connections
		party_menu.heal_requested.connect(_on_heal)
	if wait_cancel_button != null:
		wait_cancel_button.pressed.connect(cancel_choice)


func _enter_tree() -> void:
	TTouchControls.hide_for(get_tree(), HIDES_PAD)


func _exit_tree() -> void:
	TTouchControls.show_for(get_tree(), HIDES_PAD)
	unbind()


## A raid (a wild battle against a foe Dynamaxed for the whole battle): the foe's HP boxes take
## their long raid plate while it is Dynamaxed (`TBattleHpBox.raid_plate_texture`).
func set_raid(on: bool) -> void:
	for each: TBattleLayout in layouts:
		for slot: TBattleSlot in each.slots():
			if not slot.near and slot.hp_box != null:
				slot.hp_box.raid = on


func bind(value: TBattleClient) -> void:
	unbind()
	client = value
	controller = value
	ended = false
	winner = ""
	end_reason = ""
	_end_pending = false
	request = null
	_pending = null
	client.events_received.connect(_on_events)
	client.request_received.connect(_on_request)
	client.choice_rejected.connect(_on_choice_rejected)
	client.ended.connect(_on_ended)
	client.partner_waiting_changed.connect(_on_partner_waiting)
	presenter.reset(client.side)
	if client.is_partner():
		presenter.team_sides.append(client.side)
	set_layout(_per_side_of(client.format))
	for slot: TBattleSlot in _slots.values():
		slot.clear()
	_close_menus()
	message_box.show_text("")
	if client.last_request != null:
		_on_request(client.last_request)


## Binds both partners of one side playing on this machine: events and the end come from `first`;
## each partner's requests open the menus in turn, and its choices go to its own client.
func bind_partners(first: TBattleClient, second: TBattleClient) -> void:
	bind(first)
	partner_client = second
	_partner_pending = null
	second.request_received.connect(_on_partner_request)
	second.choice_rejected.connect(_on_partner_rejected)
	if second.last_request != null:
		_on_partner_request(second.last_request)


func unbind() -> void:
	if partner_client != null:
		if partner_client.request_received.is_connected(_on_partner_request):
			partner_client.request_received.disconnect(_on_partner_request)
			partner_client.choice_rejected.disconnect(_on_partner_rejected)
		partner_client = null
		_partner_pending = null
	if client == null:
		return
	if client.events_received.is_connected(_on_events):
		client.events_received.disconnect(_on_events)
		client.request_received.disconnect(_on_request)
		client.choice_rejected.disconnect(_on_choice_rejected)
		client.ended.disconnect(_on_ended)
		client.partner_waiting_changed.disconnect(_on_partner_waiting)
	client = null
	controller = null


func set_layout(p_per_side: int) -> void:
	var chosen: TBattleLayout = null
	for candidate: TBattleLayout in layouts:
		if candidate.per_side == p_per_side:
			chosen = candidate
			break
	if chosen == null and not layouts.is_empty():
		chosen = layouts[0]
	if chosen == layout and not _slots.is_empty():
		return
	layout = chosen
	_slots.clear()
	for candidate: TBattleLayout in layouts:
		candidate.set_shown(candidate == layout)
	if camera != null:
		camera.setup(layout)
	if layout == null:
		return
	var viewer: String = client.side if client != null else "p1"
	for slot: TBattleSlot in layout.slots():
		var side: String = viewer if slot.near else foe_side()
		_slots[side + slot.letter()] = slot
		if slot.hp_box != null and slot.hp_box.style == null:
			slot.hp_box.style = style


func per_side() -> int:
	return layout.per_side if layout != null else 1


func _viewer() -> String:
	return client.side if client != null else "p1"


## While on, the HP boxes stay on screen with the messages (a battle's opening).
func hold_huds(on: bool) -> void:
	if _hold_huds != on:
		_hold_huds = on
		_update_bottom_bar()


## The cursor moved to another button (not the focus a menu takes as it opens).
func _on_button_focused() -> void:
	if Engine.get_process_frames() != _menu_frame:
		TAudio.play_ui(move_sound)


func _update_bottom_bar() -> void:
	_menu_frame = Engine.get_process_frames()
	if not _bar_update_queued:
		_bar_update_queued = true
		_apply_bottom_bar.call_deferred()


## With `huds_with_messages` (B2W2) the HP boxes stay while a message is read, under the box's band;
## without it the message box and the HP boxes never show together: the box's band (its panel: B2W2's
## message window, `message_band.png`, drawn premultiplied so the screen shows through it as the
## DS blends it) while there is a message to read (no menu open, the box shown with a text), the
## boxes the rest of the time, as during a move's animation. They slide in when a menu opens.
func _apply_bottom_bar() -> void:
	_bar_update_queued = false
	var menu_open: bool = command_menu.visible or move_menu.visible or target_menu.visible or party_menu.visible or (bag_menu != null and bag_menu.visible) or (status_menu != null and status_menu.visible)
	var has_text: bool = not menu_open and not message_box.text().is_empty()
	message_box.self_modulate = Color.WHITE if has_text else Color(0.0, 0.0, 0.0, 0.0)
	var reading: bool = has_text and message_box.visible and not _hold_huds and not huds_with_messages
	var slide: bool = menu_open and not _menu_was_open and not _huds_shown
	_menu_was_open = menu_open
	if reading != _huds_shown and not slide:
		return
	_huds_shown = not reading
	for shown_layout: TBattleLayout in layouts:
		if shown_layout.hud != null:
			shown_layout.hud.modulate.a = 0.0 if reading else 1.0
		if slide:
			for slot: TBattleSlot in shown_layout.slots():
				if slot.hp_box != null and slot.hp_box.is_visible_in_tree():
					slot.hp_box.slide_in()


## The foe in a single battle (the only one a move can hit), else null.
func _lone_foe() -> TBattleState.Mon:
	if per_side() != 1 or presenter == null or presenter.state == null:
		return null
	return presenter.state.mon_at(foe_side() + "a")


func foe_side() -> String:
	var viewer: String = client.side if client != null else "p1"
	return "p2" if viewer == "p1" else "p1"


func slot_for(p_position: String) -> TBattleSlot:
	return _slots.get(p_position, null)


func active_slots() -> Array[TBattleSlot]:
	var result: Array[TBattleSlot] = []
	result.assign(_slots.values())
	return result


func texture_for(mon: TBattleState.Mon, near: bool) -> Texture2D:
	var found: TSpeciesSheet = sheet_for(mon, near)
	return found.texture if found != null else null


## The sheet of a Pokémon as this side sees it: back for `near`, front otherwise, its current form
## (`species` overrides it, as for a Gigantamax form), shiny and female when its details say so.
func sheet_for(mon: TBattleState.Mon, near: bool, species: String = "") -> TSpeciesSheet:
	if sprite_provider == null:
		return null
	var shown: String = species
	if shown.is_empty():
		shown = mon.display_species if not mon.display_species.is_empty() else mon.species
	return sprite_provider.sheet(shown, near, mon.shiny, mon.gender == "F")


func tint_for(mon: TBattleState.Mon, texture: Texture2D) -> Color:
	return sprite_provider.tint(mon.species_id(), texture) if sprite_provider != null else Color.WHITE


func type_color(type_name: String) -> Color:
	return style.type_color(type_name) if style != null else Color.WHITE


func is_choosing() -> bool:
	return command_menu.visible or move_menu.visible or target_menu.visible or party_menu.visible or (bag_menu != null and bag_menu.visible) or (status_menu != null and status_menu.visible)


func _on_events(events: Array[TBattleEvent]) -> void:
	_waiting_shown = false
	if wait_panel != null:
		wait_panel.visible = false
	presenter.enqueue(events)


func _on_request(value: TBattleRequest) -> void:
	_pending = value
	_queue_open()


func _on_partner_request(value: TBattleRequest) -> void:
	_partner_pending = value
	_queue_open()


func _on_choice_rejected(message: String) -> void:
	presenter.messages.append(message)
	if request == null:
		return
	if _pending == null:
		_pending = request if controller == client else client.last_request
	_notice = tr(&"BATTLE_REJECTED").format({"reason": tr(StringName(message))})
	_queue_open()


func _on_partner_rejected(message: String) -> void:
	if request == null or partner_client == null:
		return
	if _partner_pending == null:
		_partner_pending = request if controller == partner_client else partner_client.last_request
	_notice = tr(&"BATTLE_REJECTED").format({"reason": tr(StringName(message))})
	_queue_open()


func _on_ended(value: String) -> void:
	_end_pending = true
	winner = value
	end_reason = client.end_reason if client != null else ""
	if not presenter.is_busy():
		_finish()


func _on_idle() -> void:
	if _end_pending:
		_finish()
		return
	if _pending != null or _partner_pending != null:
		_queue_open()


func _on_layout_needed(count: int) -> void:
	if layout == null or layout.per_side != count:
		set_layout(count)


func _queue_open() -> void:
	if _open_queued or ended:
		return
	_open_queued = true
	_open_pending.call_deferred()


func _open_pending() -> void:
	_open_queued = false
	if (_pending == null and _partner_pending == null) or presenter.is_busy() or ended or _end_pending:
		return
	if partner_client != null and is_choosing() and not _has_pending(controller):
		return
	_take_pending()
	if before_request.is_valid() and not request.is_wait() and not _before_running:
		_before_running = true
		await before_request.call()
		_before_running = false
		if ended or _end_pending:
			return
	begin_request()
	if not _notice.is_empty():
		message_box.show_text(_notice)
		_notice = ""


func _has_pending(from: TBattleClient) -> bool:
	return (from == client and _pending != null) or (from == partner_client and _partner_pending != null)


## Picks the request to open: the only one pending, or with both partners on this machine the
## first one that has something to choose (a wait is dropped while the other partner chooses).
func _take_pending() -> void:
	var partner_first: bool = _partner_pending != null and (_pending == null or (_pending.is_wait() and not _partner_pending.is_wait()))
	if partner_first:
		request = _partner_pending
		controller = partner_client
		_partner_pending = null
		if _pending != null and _pending.is_wait():
			_pending = null
		return
	request = _pending
	controller = client
	_pending = null
	if _partner_pending != null and _partner_pending.is_wait() and not request.is_wait():
		_partner_pending = null


func _finish() -> void:
	if ended:
		return
	ended = true
	_end_pending = false
	_pending = null
	_partner_pending = null
	_close_menus()
	if camera != null:
		camera.leave_menu()
	if wait_panel != null:
		wait_panel.visible = false
	if not end_reason.is_empty():
		message_box.show_text(tr(StringName(end_reason)))
	finished.emit(winner)


## Starts choosing for `request` from its first slot (also used to choose again after an undo or a
## rejected choice).
func begin_request() -> void:
	_close_menus()
	_choices.clear()
	_mechanics.clear()
	_picks.clear()
	_slot_index = 0
	if wait_panel != null:
		wait_panel.visible = false
	match request.kind:
		TBattleRequest.Kind.WAIT:
			_show_waiting(false)
		TBattleRequest.Kind.TEAM_PREVIEW:
			_open_preview()
		_:
			_next_slot()


func cancel_choice() -> void:
	if controller == null or request == null or request.no_cancel:
		return
	controller.undo()
	begin_request()


## Goes back one step: from a submenu to the command menu, or to the previous Pokémon's choice.
func back() -> void:
	if _member_picking:
		member_picked.emit(0)
		return
	if bag_menu != null and bag_menu.visible:
		bag_menu.back()
		return
	if party_menu.visible and party_menu.is_showing_actions():
		party_menu.close_options()
		return
	if status_menu != null and status_menu.visible:
		_on_info()
		return
	if _info_picking and target_menu.visible:
		reopen_command()
		return
	if request == null or ended:
		return
	if target_menu.visible:
		target_menu.close()
		move_menu.effect_target = _lone_foe()
		move_menu.open(request.active[_slot_index], _blocked_mechanics(), _move_mechanic)
		message_box.reserve_menu_space(true)
		message_box.show_text("", true)
		if camera != null:
			camera.move_menu()
		return
	if move_menu.visible or (party_menu.visible and request.kind == TBattleRequest.Kind.MOVE):
		_close_menus()
		_open_command()
		return
	if request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
		if not _picks.is_empty():
			_picks.pop_back()
			_open_preview()
		return
	_previous_slot()


func _previous_slot() -> void:
	var index: int = _choices.size() - 1
	while index >= 0 and not _chosen_by_player(index):
		index -= 1
	if index < 0:
		return
	_choices.resize(index)
	_mechanics.resize(index)
	_slot_index = index
	_rebuild_picks()
	_open_slot()


func _rebuild_picks() -> void:
	_picks.clear()
	for choice: String in _choices:
		if choice.begins_with("switch "):
			_picks.append(int(choice.substr(7)))


func _slot_count() -> int:
	if request.kind == TBattleRequest.Kind.SWITCH:
		return request.force_switch.size()
	return request.active.size()


func _next_slot() -> void:
	while _slot_index < _slot_count() and (_auto_pass(_slot_index) or _is_locked(_slot_index)):
		_choices.append(LOCKED_CHOICE if not _auto_pass(_slot_index) else "pass")
		_mechanics.append("")
		_slot_index += 1
	if _slot_index >= _slot_count():
		_send()
		return
	_open_slot()


## The Pokémon of `index` is held to a move (`TBattleRequest.ActiveSlot.is_locked`): its turn is
## sent without opening the menu, as B2W2 does.
func _is_locked(index: int) -> bool:
	return request.kind == TBattleRequest.Kind.MOVE and index < request.active.size() and request.active[index].is_locked()


func _chosen_by_player(index: int) -> bool:
	return _choices[index] != "pass" and not _is_locked(index)


func _auto_pass(index: int) -> bool:
	if not request.owns(index):
		return true
	if request.kind == TBattleRequest.Kind.SWITCH:
		if not request.must_switch(index):
			return true
		return _free_switches().is_empty()
	if index < request.team.size():
		var member: TBattleRequest.TeamMember = request.team[index]
		return member.fainted or member.commanding
	return false


func _open_slot() -> void:
	_close_menus()
	if request.kind == TBattleRequest.Kind.SWITCH:
		party_menu.open(request.team, TBattlePartyMenu.Mode.FORCED, _picks, _can_go_back(), "BATTLE_CHOOSE_FORCED", sprite_provider, style)
		message_box.show_text(tr(&"BATTLE_CHOOSE_FORCED"))
		return
	_open_command()


func _open_command() -> void:
	message_box.reserve_menu_space(true)
	_show_prompt(tr(&"BATTLE_PROMPT").format({"pokemon": _active_name(_slot_index)}), not show_command_prompt)
	command_menu.set_prompt(tr(&"BATTLE_PROMPT").format({"pokemon": PROMPT_NAME % _active_name(_slot_index)}))
	command_menu.open(true, allow_run, _can_go_back(), allow_bag)
	if camera != null:
		camera.command_select(slot_for(_viewer() + char(97 + _slot_index)))


## The line over a menu row; `concealed` keeps its text but draws none of it.
func _show_prompt(text: String, concealed: bool = false) -> void:
	message_box.show_text(text, true)
	if concealed and message_box.label != null:
		message_box.label.visible_characters = 0


func _can_go_back() -> bool:
	for index: int in _choices.size():
		if _chosen_by_player(index):
			return true
	return false


func _active_name(index: int) -> String:
	return request.team[index].name if index < request.team.size() else ""


func _free_switches() -> Array[int]:
	var result: Array[int] = []
	for battle_position: int in request.switch_targets():
		if not _picks.has(battle_position):
			result.append(battle_position)
	return result


func _blocked_mechanics() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for flag: String in _mechanics:
		if not flag.is_empty():
			result.append(TBattleMoveMenu.blocked_key(flag))
	return result


func _on_fight() -> void:
	if request == null or _slot_index >= request.active.size():
		return
	_close_menus()
	_move_mechanic = ""
	move_menu.effect_target = _lone_foe()
	move_menu.open(request.active[_slot_index], _blocked_mechanics())
	message_box.reserve_menu_space(true)
	message_box.show_text("", true)
	if camera != null:
		camera.move_menu()


func _on_party() -> void:
	if request == null or _slot_index >= request.active.size():
		return
	_close_menus()
	var trapped: bool = request.active[_slot_index].trapped
	party_menu.open(request.team, TBattlePartyMenu.Mode.SWITCH, _picks, true, "BATTLE_CHOOSE_SWITCH", sprite_provider, style, trapped)
	if camera != null:
		camera.menu_changed()


func _on_run() -> void:
	if client == null:
		return
	_close_menus()
	if external_actions:
		run_requested.emit(_slot_index)
		return
	client.forfeit()
	_show_waiting(false)


func _on_bag() -> void:
	if not external_actions or request == null:
		return
	_close_menus()
	bag_requested.emit(_slot_index)


## Takes `choice` as the current slot's part (a Bag item, Run) and goes on to the next slot.
func commit_action(choice: String) -> void:
	if request == null or ended:
		return
	_commit(choice, "")


## Shows the command menu of the current slot again (a Bag closed without using anything).
## Opens the battle's own bag (on one pocket alone with `pocket`, an index of
## `TBattleBagMenu.POCKETS`) and waits for the player: the chosen item's id, or "" when they back
## out (or there is no `bag_menu`). `validate` gives why an item cannot be used, shown in the bag.
func choose_bag_item(pocket: int = -1, validate: Callable = Callable()) -> String:
	if bag_menu == null:
		return ""
	_close_menus()
	message_box.reserve_menu_space(true)
	bag_menu.open(TBag.current(), pocket, validate)
	var item_id: String = await bag_menu.finished
	bag_menu.close()
	message_box.reserve_menu_space(false)
	return item_id


## Opens the battle's party menu to pick any team member (to use an item on it) and waits: its
## 1-based team position, or 0 when the player backs out.
func choose_member(title_key: String) -> int:
	if request == null:
		return 0
	_close_menus()
	message_box.reserve_menu_space(true)
	_member_picking = true
	var none_chosen: Array[int] = []
	party_menu.open(request.team, TBattlePartyMenu.Mode.PICK, none_chosen, true, title_key, sprite_provider, style)
	var picked: int = await member_picked
	_member_picking = false
	party_menu.close()
	message_box.reserve_menu_space(false)
	return picked


## Asks which Pokémon on the field to look at (the target cards, every one choosable).
func _on_info() -> void:
	if status_menu == null or presenter == null or presenter.state == null:
		return
	_close_menus()
	message_box.reserve_menu_space(true)
	_info_picking = true
	target_menu.open(presenter.state, foe_side(), per_side(), _slot_index, TBattleTargetMenu.ANYONE, sprite_provider)
	target_menu.set_title("BATTLE_INFO_CHOOSE")


## Shows the status screen on the Pokémon chosen with the target cards (foes 1, 2; own -1, -2).
func _show_info(target: int) -> void:
	var chosen: TBattleState.Mon = presenter.state.mon_at((foe_side() if target > 0 else _viewer()) + char(96 + absi(target)))
	var mons: Array[TBattleState.Mon] = []
	for side: String in [_viewer(), foe_side()]:
		for i: int in per_side():
			var mon: TBattleState.Mon = presenter.state.mon_at(side + char(97 + i))
			if mon != null and not mon.fainted:
				mons.append(mon)
	var team: Array[TBattleRequest.TeamMember] = []
	if request != null:
		team = request.team
	_close_menus()
	message_box.reserve_menu_space(true)
	status_menu.open(mons, presenter.state, sprite_provider, maxi(mons.find(chosen), 0), team)


func reopen_command() -> void:
	if request == null or ended:
		return
	_close_menus()
	_open_command()


## The slot whose choice is being made (0 = a).
func current_slot() -> int:
	return _slot_index


func _on_move_chosen(index: int, mechanic: String) -> void:
	_move_index = index
	_move_mechanic = mechanic
	var target_type: String = move_menu.target_of(index)
	if TBattleTargetMenu.needs_target(target_type, per_side()):
		move_menu.close()
		var chosen: TBattleMoveButton = move_menu.move_buttons[index] if index < move_menu.move_buttons.size() else null
		var move_type: String = chosen.type_name if chosen != null else ""
		var move_category: String = chosen.category if chosen != null else ""
		target_menu.open(presenter.state, foe_side(), per_side(), _slot_index, target_type, sprite_provider, move_type, move_category)
		_show_prompt(tr(&"BATTLE_CHOOSE_TARGET"))
		if camera != null:
			camera.menu_changed()
		return
	_commit(move_choice(index, 0, mechanic), mechanic)


func _on_target_chosen(target: int) -> void:
	if _info_picking:
		_show_info(target)
		return
	_commit(move_choice(_move_index, target, _move_mechanic), _move_mechanic)


func _on_summary(p_position: int, moves: bool) -> void:
	if request != null and p_position >= 1 and p_position <= request.team.size():
		summary_requested.emit(request.team[p_position - 1].ident, moves)


func _on_heal(p_position: int) -> void:
	if request != null and p_position >= 1 and p_position <= request.team.size():
		heal_requested.emit(request.team[p_position - 1].ident, p_position)


## The switching party menu again, with the options of the member at `p_position` (1-based) open.
func reopen_party_options(p_position: int) -> void:
	_on_party()
	party_menu.show_options(p_position - 1)


func _on_member_chosen(p_position: int) -> void:
	if _member_picking:
		member_picked.emit(p_position)
		return
	if request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
		_picks.append(p_position)
		if _picks.size() >= preview_leads():
			_send_team()
		else:
			_open_preview()
		return
	_picks.append(p_position)
	_commit("switch %d" % p_position, "")


func _commit(choice: String, mechanic: String) -> void:
	_choices.append(choice)
	_mechanics.append(mechanic)
	_slot_index += 1
	_close_menus()
	_next_slot()


## How many leads this seat picks at team preview: one per slot it owns.
func preview_leads() -> int:
	if request == null:
		return 0
	if not request.slots.is_empty():
		return request.slots.size()
	return mini(per_side(), request.team.size())


func _open_preview() -> void:
	_close_menus()
	party_menu.open(request.team, TBattlePartyMenu.Mode.PREVIEW, _picks, not _picks.is_empty(), "BATTLE_CHOOSE_LEAD", sprite_provider, style)
	message_box.show_text(tr(&"BATTLE_CHOOSE_LEAD"))


func _send_team() -> void:
	var order: String = ""
	for battle_position: int in _picks:
		order += str(battle_position)
	for i: int in request.team.size():
		if not _picks.has(i + 1) and not request.team[i].partner:
			order += str(i + 1)
	_close_menus()
	_dispatch("team " + order)


func _send() -> void:
	_dispatch(", ".join(_choices))


func _dispatch(choice: String) -> void:
	_close_menus()
	if camera != null:
		camera.leave_menu()
	_show_waiting(not request.no_cancel and not _is_final(choice))
	choice_sent.emit(choice)
	if controller != null:
		controller.choose(choice)
	if _partner_pending != null or (partner_client != null and _pending != null):
		_queue_open()


func _is_final(choice: String) -> bool:
	for part: String in choice.split(","):
		for prefix: String in final_choices:
			if part.strip_edges().begins_with(prefix):
				return true
	return false


func _show_waiting(can_cancel: bool) -> void:
	_waiting_shown = true
	if wait_panel != null:
		wait_panel.visible = can_cancel and (client == null or client.waits_for_players())
	if partner_client != null or (client != null and client.is_partner()):
		message_box.show_text(tr(&"BATTLE_WAITING_PARTNER" if is_waiting_for_partner() else &"BATTLE_WAITING"))
		return
	# Against the game itself the answer comes at once: the line is only for a real wait.
	message_box.show_text("", true)
	await get_tree().create_timer(WAITING_DELAY).timeout
	if _waiting_shown and not ended and not is_choosing() and not presenter.is_busy():
		message_box.show_text(tr(&"BATTLE_WAITING_PARTNER" if is_waiting_for_partner() else &"BATTLE_WAITING"))


## True while this seat's partner, on another scene or machine, still owes a choice (partner seats
## only; with both partners in this scene the next one simply gets the menus).
func is_waiting_for_partner() -> bool:
	return partner_client == null and client != null and client.is_partner() and client.partner_waiting


func _on_partner_waiting(_waiting: bool) -> void:
	if _waiting_shown and not ended and not is_choosing() and not presenter.is_busy():
		message_box.show_text(tr(&"BATTLE_WAITING_PARTNER" if is_waiting_for_partner() else &"BATTLE_WAITING"))


func _close_menus() -> void:
	_waiting_shown = false
	_info_picking = false
	command_menu.close()
	move_menu.close()
	target_menu.close()
	party_menu.close()
	if bag_menu != null:
		bag_menu.close()
	if status_menu != null:
		status_menu.close()
	message_box.reserve_menu_space(false)


func _on_message_advanced() -> void:
	presenter.skip()


func _unhandled_input(event: InputEvent) -> void:
	if client == null or not is_visible_in_tree() or event.is_echo():
		return
	if _action(event, TPad.B) or event.is_action_pressed(&"ui_cancel"):
		if is_choosing():
			TAudio.play_ui(cancel_sound)
			back()
			accept_event()
		return
	if _action(event, TPad.L) or _action(event, TPad.R):
		var step: int = -1 if _action(event, TPad.L) else 1
		if status_menu != null and status_menu.visible:
			TAudio.play_ui(move_sound)
			status_menu.turn(step)
			accept_event()
		elif bag_menu != null and bag_menu.visible:
			TAudio.play_ui(move_sound)
			bag_menu.turn_page(step)
			accept_event()
		return
	if _action(event, TPad.A):
		var focus: Control = get_viewport().gui_get_focus_owner()
		var button: BaseButton = focus as BaseButton
		if button != null and is_ancestor_of(button) and button.is_visible_in_tree() and not button.disabled:
			if button.toggle_mode:
				button.button_pressed = not button.button_pressed
			else:
				button.pressed.emit()
		else:
			presenter.skip()
		accept_event()
		return
	var direction: StringName = _direction(event)
	if direction != &"":
		_push_direction.call_deferred(direction)
		accept_event()


func _push_direction(direction: StringName) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = direction
	press.pressed = true
	get_viewport().push_input(press)
	var release: InputEventAction = InputEventAction.new()
	release.action = direction
	get_viewport().push_input(release)


func _direction(event: InputEvent) -> StringName:
	if _action(event, TPad.DPAD_UP) or _action(event, TPad.LSTICK_UP):
		return &"ui_up"
	if _action(event, TPad.DPAD_DOWN) or _action(event, TPad.LSTICK_DOWN):
		return &"ui_down"
	if _action(event, TPad.DPAD_LEFT) or _action(event, TPad.LSTICK_LEFT):
		return &"ui_left"
	if _action(event, TPad.DPAD_RIGHT) or _action(event, TPad.LSTICK_RIGHT):
		return &"ui_right"
	return &""


func _action(event: InputEvent, button: int) -> bool:
	var action: StringName = TPad.action(button)
	return InputMap.has_action(action) and event.is_action_pressed(action)


static func move_choice(index: int, target: int, mechanic: String) -> String:
	var choice: String = "move %d" % (index + 1)
	if target != 0:
		choice += " %d" % target
	if not mechanic.is_empty():
		choice += " " + mechanic
	return choice


func _per_side_of(format: String) -> int:
	if format.contains("triples"):
		return 3
	if format.contains("doubles"):
		return 2
	return 1
