class_name TBattlePresenter
extends Node
## Plays a battle's events as a timeline: each event updates `state`, then shows itself (a message
## built from translation keys, an HP bar tween, a switch, a faint, an effect) and the next one waits
## until it is done. `speed` scales every duration; 0 plays everything at once (tests, replays).
## Events that arrive while playing are queued. `idle` is emitted when the queue runs out.
## With a `camera`, it follows Black 2 / White 2: a move animation fades the message box out and
## hides every HP box while the camera plays the move's B2W2 track, then shows them again; a stat
## change effect is played once per run of stat-ups (or stat-downs) of one Pokémon (one "last
## effect + Pokémon" pair: messages do not break the run, an ability does); a fainting Pokémon's HP
## box goes before its faint, a switched-in one's after its entrance, a withdrawn one's after it
## leaves.

signal idle
signal event_played(event: TBattleEvent)
signal message_shown(text: String)
signal turn_started(turn: int)
signal layout_needed(per_side: int)
## A move's animation starts (after the UI is hidden) and ends (before the UI comes back).
signal animation_started(move_id: String)
signal animation_finished(move_id: String)

## How `TBattleSetup` joins the two partners' names into the side's player name.
const TEAM_JOINER: String = " & "

@export var scene: TBattleScene
@export var effects: TBattleEffects
@export var camera: TBattleCamera
@export var message_box: TBattleMessageBox
## The sounds of a hit: a normal one, a super effective one and a not very effective one.
@export var hit_sound: AudioStream
@export var hit_super_sound: AudioStream
@export var hit_weak_sound: AudioStream
## The sound of an HP bar starting to fill.
@export var heal_sound: AudioStream
@export var clock: Timer
@export var message_time: float = 1.1
## Speed (and pitch) of a fainting Pokémon's cry: pokebw2's faint effect (`effects/010.s`,
## `PlayCry EFFVM_ATTACKER, -5120`: a wave speed of 32768 - 5120 out of 32768, about 2.9 semitones
## lower and 1.19 times longer). pokeemerald's `CRY_MODE_FAINT` is about 0.79.
@export var faint_cry_speed: float = 0.84375
## The Pokémon falls only once its cry has ended (pokebw2's `Wait EFFVM_WAIT_CRY` before
## `SEQ_SE_DEAD` and the drop); off, it falls while it cries.
@export var faint_after_cry: bool = true
## The longest the fall waits for the cry, in seconds.
@export var faint_cry_wait_limit: float = 3.0
@export var short_message_time: float = 0.7
@export var hp_time: float = 0.6
## The trainer's presentation before this client's side Mega Evolves or Dynamaxes
## (`effects/mega_cutin.tscn`, `effects/dynamax_cutin.tscn`) and what the trainer says, one message
## per translation key. Without keys there is no presentation; the other side never has one.
@export var mega_cutin_scene: PackedScene
@export var mega_call_keys: Array[StringName] = [&"BATTLE_MSG_MEGA_CALL_1", &"BATTLE_MSG_MEGA_CALL_2"]
@export var dynamax_cutin_scene: PackedScene
@export var dynamax_call_keys: Array[StringName] = [&"BATTLE_MSG_DYNAMAX_CALL_1", &"BATTLE_MSG_DYNAMAX_CALL_2"]
@export var gigantamax_call_keys: Array[StringName] = [&"BATTLE_MSG_DYNAMAX_CALL_1", &"BATTLE_MSG_GIGANTAMAX_CALL_2"]
## The ability pop-up (`ability_popup.tscn`, B2W2's), one per side, and where each stands on the
## screen once in: B2W2's places at x2, the player's on the left edge and the foe's on the right.
@export var ability_popup_scene: PackedScene = preload("res://addons/tessera_pokebw2/battle/scene/ability_popup.tscn")
@export var ability_popup_player_at: Vector2 = Vector2(0.0, 224.0)
@export var ability_popup_foe_at: Vector2 = Vector2(368.0, 96.0)
## Duration multiplier: 2 plays twice as fast, 0 skips every wait.
@export var speed: float = 1.0:
	set(value):
		speed = value
		if effects != null:
			effects.speed = value
		if camera != null:
			camera.speed = value
## Plays a Pokémon's cry when it comes in and, lower, when it faints (`TBw2Cries`).
## How long the HP boxes take to slide in before the battle goes on.
const ENTRY_BOX_TIME: float = 0.35
const HIT_SUPER: String = "super"
const HIT_WEAK: String = "weak"
## The weathers that hurt at the end of a turn and their lines.
const WEATHER_DAMAGE: Dictionary[String, StringName] = {"Sandstorm": &"BATTLE_MSG_HURT_SANDSTORM", "Hail": &"BATTLE_MSG_HURT_HAIL"}
## The moves that trap the target for some turns (Showdown's `partiallytrapped`) and B2W2's line
## when it gets trapped; one not listed uses BATTLE_MSG_TRAP_MOVE. Each turn it is hurt
## (BATTLE_MSG_HURT_BY_MOVE) and at the end freed (BATTLE_MSG_FREED_FROM).
const TRAP_LINES: Dictionary[String, StringName] = {"Bind": &"BATTLE_MSG_TRAP_BIND", "Wrap": &"BATTLE_MSG_TRAP_WRAP",
	"Clamp": &"BATTLE_MSG_TRAP_CLAMP", "Whirlpool": &"BATTLE_MSG_TRAP_WHIRLPOOL", "Fire Spin": &"BATTLE_MSG_TRAP_FIRE_SPIN",
	"Sand Tomb": &"BATTLE_MSG_TRAP_SAND_TOMB", "Magma Storm": &"BATTLE_MSG_TRAP_MAGMA_STORM"}
## The lines of one move's hits: what is told of each (held back) and its damage.
## Lines that do not end a move's hits (the engine's notes between them). `-anim` is among them
## but plays its move's animation: Showdown's strike of a two-turn move that skipped its wait (Solar
## Beam in the sun, a Power Herb), after its `-prepare`, as B2W2 plays the charge and then the hit.
const SILENT_LINES: PackedStringArray = ["debug", "", "-anim", "-hint"]
## Moves whose first turn takes the user out of sight until it strikes (Fly, Dig...). B2W2's
## animation hides it itself (`McssSetMode` 3, `TBw2MoveAnimation.mon_vanish`) and shows it in the
## second turn's; a Pokémon an animation left hidden is shown again, whatever happens, when it has
## moved, cannot move, faints or leaves. For these moves it is hidden after the first turn even
## when the animation played does not do it (another set's, or none).
const AWAY_MOVES: PackedStringArray = ["fly", "bounce", "dig", "dive", "phantomforce", "shadowforce", "skydrop"]
const HIT_LINES: PackedStringArray = ["-supereffective", "-resisted", "-crit", "-damage"]
## What a move's target answers with when the move does nothing to it, so its animation is not
## played: it is immune, it protected itself or its ability took the move.
const BLOCK_LINES: PackedStringArray = ["-immune", "-heal", "-boost", "-start", "-ability", "-activate", "-fail"]
## The statuses whose effect plays again when they stop a move, and when they hurt.
const CANT_STATUSES: PackedStringArray = ["slp", "par", "frz"]
const HURT_STATUSES: PackedStringArray = ["psn", "tox", "brn"]
const PROTECTIONS: PackedStringArray = ["Protect", "Detect", "Max Guard", "Spiky Shield", "King's Shield", "Baneful Bunker", "Obstruct", "Silk Trap", "Burning Bulwark", "Wide Guard", "Quick Guard"]

var _hit_kinds: Dictionary[String, String] = {}
var _after_hits: Array[Array] = []
var cries: bool = true
## How far one of the player's Pokémon is toward its next level (0 to 1, or -1 unknown), for its
## experience bar when it comes in: `func(ident: String) -> float`. The wild battle sets it.
var exp_fraction_for: Callable = Callable()

var state: TBattleState = TBattleState.new()
var messages: PackedStringArray = PackedStringArray()
## Players of events Showdown does not send (a wild battle's Ball, experience...): event type to
## `func(event: TBattleEvent) -> void`, awaited in the timeline instead of the default.
var custom_events: Dictionary[String, Callable] = {}
## The name of the other side's Pokémon in messages ("the opposing {name}", "the wild {name}").
var foe_name_key: StringName = &"BATTLE_FOE_NAME"
## When set, the other side's Pokémon come in with this message ({pokemon}) instead of being sent
## out by a trainer (a wild Pokémon appears).
var foe_appear_key: StringName = &""
## The other side's first Pokémon appear before this side sends out its own (a wild battle).
var foes_first: bool = false
## A raid (`TBw2WildBattle`, context `raid`): the other side's Pokémon come out already Dynamaxed,
## giant with their aura from the first frame (`TBattleEffects.dynamax_at_once`), in their
## Gigantamax form with `raid_gigantamax`; the simulator's Dynamax that follows plays nothing.
var raid: bool = false
var raid_gigantamax: bool = false
## A trainer battle's way for a foe to Dynamax (set by its owner, `TBw2WildBattle`): once the
## Pokémon is in its Ball, `foe_comeback` (awaited) brings the trainer back on the stage and
## `foe_comeback_leave` (awaited) sends it away before it throws the Dynamax Ball
## (`_play_foe_dynamax`). Empty: the scene's Dynamax transition, as for the player's Pokémon.
var foe_comeback: Callable = Callable()
var foe_comeback_leave: Callable = Callable()
## A trainer battle's opening, set by its owner (`TBw2WildBattle`): `foe_intro` is awaited before
## the foes' first "X sent out Y!" (the trainer appears and challenges) and `foe_leave` is called
## as they come in (the trainer goes).
var foe_intro: Callable = Callable()
var foe_leave: Callable = Callable()
## The states of a side's party for its ball gauge (`func(own: bool) -> Array[int]`, one
## `TBattleBallGauge.State` a place), set by the battle's owner; without it no gauge shows.
var ball_states: Callable = Callable()
## Shows the player's trainer as its first Pokémon is about to be sent out (`func() -> bool`, true
## when it shows), set by the battle's owner: then that Pokémon is thrown from its hand
## (`TBattleEffects.player_throw`, `send_out` from `own_throw_from`) while "Go!" shows.
var own_intro: Callable = Callable()
## Where the player's Ball leaves from, from the trainer's feet, in its sprite's pixels.
@export var own_throw_from: Vector2 = Vector2(30.0, -100.0)
var _own_thrower: TBattleTrainerSprite = null
## A team battle's second player (two players against the computer): set up the layout's
## `near_partner` and return true to have it throw the near "b" Pokémon beside the player's
## trainer, both together.
var partner_intro: Callable = Callable()
var _partner_thrower: TBattleTrainerSprite = null
## The foe trainer is two people (a double battle trainer: twins, backers, hooligans), so its
## lines take the plural (`BATTLE_MSG_SENT_OUT_PAIR`).
var foe_pair: bool = false
## The names of two foe trainers battling together, the first's and the second's, whose Pokémon
## take the first and the second slot; empty for one trainer.
var foe_names: PackedStringArray = PackedStringArray()
## How long the line of a trainer sending out its Pokémon stays once typed (measured on the real
## game: 88 frames); then the message window fades out (`hide_ui`) as the Ball is thrown, and comes
## back once the Pokémon is out.
@export var trainer_send_hold: float = 1.47
var _thrown_from: Node2D = null
## Say who won or that it was a tie when the battle ends (a wild battle does not).
var announce_end: bool = true
## Sides played by two partners (set by the scene): their win message is the plural one.
var team_sides: PackedStringArray = PackedStringArray()

var _queue: Array[TBattleEvent] = []
var _head: int = 0
var _running: bool = false
var _last_effect: StringName = &""
var _last_effect_actor: String = ""
var _prepared: Dictionary[String, String] = {}
## The Pokémon whose Dynamax just started or ended: the simulator's next line for it is a silent
## `-heal` that only resizes its HP (`conditions/dynamax.gd`), shown without the heal's effect and sound.
var _dynamax_resized: String = ""
var _away: Dictionary[String, bool] = {}
## The Pokémon each one took out of sight with it (Sky Drop's target), shown again with it.
var _carried: Dictionary[String, String] = {}
var _pending_forms: Dictionary[String, Callable] = {}
var _ui_hidden: bool = false
var _fade: Tween = null
var _ability_popups: Dictionary[bool, TBattleAbilityPopup] = {}


func _ready() -> void:
	if effects != null:
		effects.speed = speed
	if camera != null:
		camera.speed = speed


func reset(viewer: String) -> void:
	state = TBattleState.new(viewer)
	team_sides.clear()
	messages.clear()
	_queue.clear()
	_head = 0
	_last_effect = &""
	_last_effect_actor = ""
	_prepared.clear()
	_away.clear()
	_carried.clear()
	_pending_forms.clear()


func enqueue(events: Array[TBattleEvent]) -> void:
	_queue.append_array(_foes_first(events) if foes_first else events)
	if not _running:
		_run()


## The battle's opening with the other side's switch-ins moved before this side's.
func _foes_first(events: Array[TBattleEvent]) -> Array[TBattleEvent]:
	var start: int = -1
	for i: int in events.size():
		if events[i].type == "start":
			start = i
			break
	if start < 0:
		return events
	var own: Array[TBattleEvent] = []
	var foes: Array[TBattleEvent] = []
	var end: int = start + 1
	while end < events.size() and events[end].type == "switch":
		if state.is_own(events[end].actor_side()):
			own.append(events[end])
		else:
			foes.append(events[end])
		end += 1
	var ordered: Array[TBattleEvent] = events.slice(0, start + 1)
	ordered.append_array(foes)
	ordered.append_array(own)
	ordered.append_array(events.slice(end))
	return ordered


func is_busy() -> bool:
	return _running or _head < _queue.size()


func skip() -> void:
	if message_box != null:
		message_box.finish_typing()
	if clock != null and not clock.is_stopped():
		clock.stop()
		clock.timeout.emit()


func wait(seconds: float) -> void:
	if speed <= 0.0 or seconds <= 0.0 or clock == null:
		return
	clock.start(seconds / speed)
	await clock.timeout


func say(text: String, hold: float = -1.0) -> void:
	if text.is_empty():
		return
	var sentence: String = capitalize_first(contract(text))
	messages.append(sentence)
	if message_box != null:
		message_box.show_text(sentence, speed <= 0.0)
	message_shown.emit(sentence)
	if message_box != null and message_box.is_typing():
		await message_box.typed
	await wait(message_time if hold < 0.0 else hold)


func _run() -> void:
	_running = true
	while _head < _queue.size():
		var event: TBattleEvent = _queue[_head]
		_head += 1
		var entries: Array[TBattleEvent] = _entry_group(event)
		if entries.size() > 1:
			_head += entries.size() - 1
			await _play_entries(entries)
			for entry: TBattleEvent in entries:
				event_played.emit(entry)
			continue
		await play(event)
		event_played.emit(event)
	if not _after_hits.is_empty():
		await _say_after_hits()
	_queue.clear()
	_head = 0
	_running = false
	hide_abilities()
	if scene != null:
		scene.hold_huds(false)
	idle.emit()


## Shows one event. Override in a subclass to change how an event plays; call `super` for the rest.
func play(event: TBattleEvent) -> void:
	state.reveal(event)
	var resized: String = _dynamax_resized
	_dynamax_resized = ""
	if not _after_hits.is_empty() and not event.type in HIT_LINES and not event.type in SILENT_LINES:
		await _say_after_hits()
	if custom_events.has(event.type):
		await custom_events[event.type].call(event)
		return
	if event.type == "-ability" or event.from.begins_with("ability:"):
		clear_last_effect()
		await _show_ability(event)
	elif not event.type.begins_with("-") and not event.type in SILENT_LINES:
		hide_abilities()
	match event.type:
		"gametype":
			state.apply(event)
			layout_needed.emit(state.active_per_side)
		"switch", "drag", "replace":
			_set_away(event.actor, false)
			await _play_switch(event)
		"move":
			state.apply(event)
			var user: TBattleSlot = _slot(event.actor)
			await say(_text(&"BATTLE_MSG_MOVE", {"pokemon": name_of(event.actor), "move": event.arg(1)}), short_message_time)
			if user != null and not event.has_tag("still") and not event.has_tag("miss") and not _move_is_blocked(event):
				var move_id: String = TBattleSpriteProvider.to_id(event.arg(1))
				var variant: int = 1 if _prepared.get(event.actor, "") == move_id else 0
				_prepared.erase(event.actor)
				await play_move_animation(user, _slot(event.arg(2)), move_id, variant)
			_prepared.erase(event.actor)
			_set_away(event.actor, false)
			if user != null and user.gone:
				user.set_gone(false)
				user.set_shadow_gone(false)
		"-damage":
			_show_hit(event.actor)
			await _play_damage(event)
		"-heal":
			if event.actor == resized and event.from.is_empty() and event.has_tag("silent"):
				state.apply(event)
				await _update_hp(event.actor)
			else:
				await _play_heal(event)
		"-sethp":
			state.apply(event)
			await _update_hp(event.actor)
		"faint":
			_set_away(event.actor, false)
			await _play_faint(event)
		"detailschange", "-formechange", "-transform":
			await _play_form(event)
		"-status":
			state.apply(event)
			_refresh_box(event.actor)
			await _play_status(event.actor, event.arg(1))
			await say(_text(StringName("BATTLE_MSG_STATUS_" + event.arg(1).to_upper()), {"pokemon": name_of(event.actor)}))
		"-curestatus":
			var status: String = event.arg(1)
			state.apply(event)
			_refresh_box(event.actor)
			if not event.has_tag("silent"):
				await say(_cure_text(event.actor, status))
		"-cureteam":
			state.apply(event)
			for slot: TBattleSlot in scene.active_slots():
				if slot.mon != null and slot.hp_box != null:
					slot.hp_box.refresh(slot.mon)
		"-boost", "-unboost":
			await _play_boost(event)
		"-setboost", "-clearnegativeboost", "-swapboost", "-copyboost", "-invertboost":
			state.apply(event)
		"-clearboost":
			state.apply(event)
			await say(_text(&"BATTLE_MSG_CLEAR_BOOST", {"pokemon": name_of(event.actor)}))
		"-clearallboost":
			state.apply(event)
			await say(_text(&"BATTLE_MSG_CLEAR_ALL_BOOST", {}))
		"-supereffective":
			_hit_kinds[TBattleState.position_of(event.actor)] = HIT_SUPER
			_after_hits.append([&"BATTLE_MSG_SUPER", event.actor])
		"-resisted":
			_hit_kinds[TBattleState.position_of(event.actor)] = HIT_WEAK
			_after_hits.append([&"BATTLE_MSG_RESISTED", event.actor])
		"-immune":
			await say(_text(&"BATTLE_MSG_IMMUNE", {"pokemon": name_of(event.actor)}))
		"-crit":
			_after_hits.append([&"BATTLE_MSG_CRIT", event.actor])
		"-miss":
			var target: String = event.arg(1)
			await say(_text(&"BATTLE_MSG_MISS", {"pokemon": name_of(target if not target.is_empty() else event.actor)}))
		"-fail":
			await say(_text(&"BATTLE_MSG_FAIL", {}))
		"-nothing":
			await say(_text(&"BATTLE_MSG_NOTHING", {}))
		"-notarget":
			await say(_text(&"BATTLE_MSG_NO_TARGET", {}))
		"-ohko":
			await say(_text(&"BATTLE_MSG_OHKO", {}))
		"-hitcount":
			var count: int = int(event.arg(1, "1"))
			await say(_text(&"BATTLE_MSG_HIT_ONCE" if count == 1 else &"BATTLE_MSG_HIT_COUNT", {"count": count}))
		"cant":
			_prepared.erase(event.actor)
			_set_away(event.actor, false)
			await say(_cant_text(event))
			if event.arg(1) in CANT_STATUSES:
				await _play_status(event.actor, event.arg(1))
		"-weather":
			await _play_weather(event)
		"-fieldstart", "-fieldend":
			state.apply(event)
			var field: String = TBattleState.effect_name(event.arg(0))
			await effects.field(TBattleSpriteProvider.to_id(field), event.type == "-fieldstart", _stage_space())
			var prefix: String = "BATTLE_FIELD_START_" if event.type == "-fieldstart" else "BATTLE_FIELD_END_"
			var known: String = _maybe(prefix + TBattleSpriteProvider.to_id(field).to_upper(), {})
			if known.is_empty():
				known = _text(&"BATTLE_MSG_EFFECT_START" if event.type == "-fieldstart" else &"BATTLE_MSG_EFFECT_END", {"effect": field})
			await say(known)
		"-sidestart", "-sideend":
			var own: bool = state.is_own(event.arg(0).substr(0, 2))
			var side_effect: String = TBattleState.effect_name(event.arg(1))
			var key: String = ("BATTLE_MSG_SIDE_START_" if event.type == "-sidestart" else "BATTLE_MSG_SIDE_END_") + ("OWN" if own else "FOE")
			if side_effect == "Mist" and event.type == "-sidestart":
				key = "BATTLE_MSG_MIST_OWN" if own else "BATTLE_MSG_MIST_FOE"
			await say(_text(StringName(key), {"effect": side_effect}))
		"-start", "-end":
			await _play_volatile(event)
		"-activate", "-singleturn":
			var activated: String = TBattleState.effect_name(event.arg(1))
			if activated == "confusion":
				await _play_status(event.actor, "confusion")
				await say(_text(&"BATTLE_MSG_IS_CONFUSED", {"pokemon": name_of(event.actor)}))
			elif activated == "Attract":
				await _play_status(event.actor, "attract")
			if activated == "Protect" or activated == "Max Guard" or activated == "Detect":
				await say(_text(&"BATTLE_MSG_PROTECT", {"pokemon": name_of(event.actor)}))
			elif TRAP_LINES.has(activated) or (event.arg(1).begins_with("move: ") and _traps(activated)):
				await say(_text(TRAP_LINES.get(activated, &"BATTLE_MSG_TRAP_MOVE"), {"pokemon": name_of(event.actor),
					"user": name_of(event.of), "move": activated}))
		"-ability":
			await wait(short_message_time)
		"-enditem":
			if event.has_tag("eat"):
				await say(_text(&"BATTLE_MSG_ATE", {"pokemon": name_of(event.actor), "item": event.arg(1)}))
			elif not event.has_tag("silent"):
				await say(_text(&"BATTLE_MSG_ENDITEM", {"pokemon": name_of(event.actor), "item": event.arg(1)}))
		"-anim":
			var striking: TBattleSlot = _slot(event.actor)
			if striking != null and not _move_is_blocked(event):
				var anim_id: String = TBattleSpriteProvider.to_id(event.arg(1))
				var strike: int = 1 if _prepared.get(event.actor, "") == anim_id else 0
				_prepared.erase(event.actor)
				await play_move_animation(striking, _slot(event.arg(2)), anim_id, strike)
		"-prepare":
			var charging: TBattleSlot = _slot(event.actor)
			var charge_id: String = TBattleSpriteProvider.to_id(event.arg(1))
			_prepared[event.actor] = charge_id
			var charge_values: Dictionary = {"pokemon": name_of(event.actor), "move": event.arg(1), "target": name_of(event.arg(2)) if not event.arg(2).is_empty() else ""}
			var charge_text: String = _maybe("BATTLE_MSG_PREPARE_" + charge_id.to_upper(), charge_values)
			await say(charge_text if not charge_text.is_empty() else _text(&"BATTLE_MSG_PREPARE", charge_values))
			if charging != null:
				await play_move_animation(charging, _slot(event.arg(2)), charge_id, 0)
				if charging.gone or charge_id in AWAY_MOVES:
					_set_away(event.actor, true)
				var taken: TBattleSlot = _slot(event.arg(2))
				if taken != null and taken != charging and taken.gone:
					_away[event.arg(2)] = true
					_carried[event.actor] = event.arg(2)
		"-mega":
			state.apply(event)
			var mega_name: String = name_of(event.actor)
			if event.arg(2).is_empty():
				var wish: String = _text(&"BATTLE_MSG_MEGA_WISH", {"trainer": trainer_name(event.actor_side()), "pokemon": mega_name})
				if state.is_own(event.actor_side()):
					await _trainer_call(mega_cutin_scene, PackedStringArray([wish]))
				else:
					await say(wish)
			elif state.is_own(event.actor_side()):
				await _trainer_call(mega_cutin_scene, _lines(mega_call_keys))
			elif state.players.get(event.actor_side(), "").is_empty():
				await say(_text(&"BATTLE_MSG_MEGA_REACT", {"pokemon": mega_name}))
			else:
				await say(_text(&"BATTLE_MSG_MEGA_REACT_TRAINER", {"pokemon": mega_name, "item": event.arg(2), "trainer": trainer_name(event.actor_side())}))
			await _play_transition(event, effects.mega, &"BATTLE_MSG_MEGA")
		"-primal":
			state.apply(event)
			await _play_transition(event, effects.primal, &"BATTLE_MSG_PRIMAL")
		"-burst":
			state.apply(event)
			_refresh_box(event.actor)
			var burst_slot: TBattleSlot = _slot(event.actor)
			if burst_slot != null:
				await _focused(burst_slot, effects.ultra_burst.bind(burst_slot))
			await say(_text(&"BATTLE_MSG_ULTRA_BURST", {"pokemon": name_of(event.actor)}))
		"-zpower":
			var z_slot: TBattleSlot = _slot(event.actor)
			if z_slot != null:
				await _focused(z_slot, effects.z_power.bind(z_slot))
			await say(_text(&"BATTLE_MSG_ZPOWER", {"pokemon": name_of(event.actor)}))
			await say(_text(&"BATTLE_MSG_ZPOWER_MOVE", {"pokemon": name_of(event.actor)}))
			if z_slot != null:
				await effects.z_power_end(z_slot)
		"-terastallize":
			state.apply(event)
			_refresh_box(event.actor)
			var tera_slot: TBattleSlot = _slot(event.actor)
			if tera_slot != null:
				await _focused(tera_slot, effects.terastallize.bind(tera_slot, scene.type_color(event.arg(1))))
			await say(_text(&"BATTLE_MSG_TERA", {"pokemon": name_of(event.actor), "type": tr(StringName("BATTLE_TYPE_" + event.arg(1).to_upper()))}))
		"message", "-message":
			await say(event.arg(0))
		"turn":
			state.apply(event)
			_show_strays()
			turn_started.emit(state.turn)
		"win":
			state.apply(event)
			if not announce_end:
				return
			var winner_side: String = state.players.find_key(event.arg(0)) if state.players.values().has(event.arg(0)) else ""
			if team_sides.has(winner_side):
				await say(_text(&"BATTLE_MSG_WIN_TEAM", {"trainer": team_name(event.arg(0))}))
			else:
				await say(_text(&"BATTLE_MSG_WIN", {"trainer": event.arg(0)}))
		"tie":
			state.apply(event)
			if not announce_end:
				return
			await say(_text(&"BATTLE_MSG_TIE", {}))
		"player":
			state.apply(event)
		_:
			state.apply(event)


## `event` and the events right after it when they are one side's Pokémon entering empty places
## (the start of a battle with several Pokémon a side): they are shown together.
func _entry_group(event: TBattleEvent) -> Array[TBattleEvent]:
	var group: Array[TBattleEvent] = []
	if custom_events.has("switch"):
		return group
	var index: int = _head - 1
	while index < _queue.size():
		var next: TBattleEvent = _queue[index]
		if next.type != "switch" or next.actor_side() != event.actor_side() or state.mon_at(TBattleState.position_of(next.actor)) != null:
			break
		group.append(next)
		index += 1
	return group


## One side's Pokémon entering together, the HP boxes staying on screen with the messages until
## the player's Pokémon are in. The foes come in at once, then their HP boxes slide in; a wild
## Pokémon's line shows first and its HP box once the line is over, as B2W2
## (`BtlvScu_EncountWildSingle`: `BtlvScuGauge_Show` when the message is done); a trainer's line
## shows before they come in. The player's are called and come
## in at once under that message; then it hides and their HP boxes slide in.
func _play_entries(events: Array[TBattleEvent]) -> void:
	var own: bool = state.is_own(events[0].actor_side())
	var wild: bool = not own and foe_appear_key != &""
	scene.hold_huds(true)
	var slots: Array[TBattleSlot] = []
	var mons: Array[TBattleState.Mon] = []
	var names: PackedStringArray = PackedStringArray()
	for event: TBattleEvent in events:
		var mon: TBattleState.Mon = state.apply(event)
		mons.append(mon)
		names.append(mon.name)
		slots.append(scene.slot_for(TBattleState.position_of(event.actor)))
	if own:
		await _own_gauge_in()
		if _own_thrower == null:
			await say(_text(&"BATTLE_MSG_GO", {"pokemon": _join_names(names)}), short_message_time)
	elif not wild:
		await _foe_opening()
		if foe_names.size() == 2 and names.size() == 2:
			await say(_text(&"BATTLE_MSG_SENT_OUT", {"trainer": foe_names[0], "pokemon": names[0]}), _send_hold())
			await hide_ui(false)
			show_ui()
			await say(_text(&"BATTLE_MSG_SENT_OUT", {"trainer": foe_names[1], "pokemon": names[1]}), _send_hold())
		else:
			await say(_text(&"BATTLE_MSG_SENT_OUT_PAIR" if foe_pair else &"BATTLE_MSG_SENT_OUT", {"trainer": trainer_name(events[0].actor_side()), "pokemon": _join_names(names)}), _send_hold())
		await _foe_going()
	var pending: Array[int] = [0]
	var said: Array[bool] = [true]
	if own and _own_thrower != null:
		said[0] = false
		effects.player_throw(_own_thrower)
		if _partner_thrower != null:
			effects.player_throw(_partner_thrower)
		_say_then(_text(&"BATTLE_MSG_GO", {"pokemon": _join_names(names)}), said)
	for i: int in slots.size():
		var slot: TBattleSlot = slots[i]
		if slot == null:
			continue
		var sheet: TSpeciesSheet = scene.sheet_for(mons[i], slot.near)
		slot.show_mon(mons[i], sheet, scene.tint_for(mons[i], sheet.texture if sheet != null else null))
		_raid_appear(slot)
		if own and slot.hp_box != null and exp_fraction_for.is_valid():
			var fraction: float = float(exp_fraction_for.call(events[i].actor))
			if fraction >= 0.0:
				slot.hp_box.set_exp(fraction, 0.0)
		if slot.hp_box != null:
			slot.hp_box.visible = false
		pending[0] += 1
		if wild:
			_note_effect(&"wild_appear", events[i].actor)
			_enter_wild(slot, pending, mons[i].species if cries else "")
		else:
			_note_effect(&"switch_in", events[i].actor)
			_enter(slot, pending, mons[i].species if cries else "")
	if camera != null and not slots.is_empty() and slots[0] != null:
		camera.play_effect(_entry_shot(own), slots[0])
	while pending[0] > 0 or not said[0]:
		await get_tree().process_frame
	_thrown_from = null
	_own_thrower = null
	_partner_thrower = null
	await _camera_done()
	if own:
		_clear_gauge(scene.player_ball_gauge)
		await hide_ui(false)
		show_ui()
	if wild:
		for mon: TBattleState.Mon in mons:
			await say(_text(foe_appear_key, {"pokemon": mon.name}), short_message_time)
	for i: int in slots.size():
		if slots[i] != null and slots[i].hp_box != null and slots[i].mon == mons[i]:
			slots[i].hp_box.visible = true
	if wild:
		await wait(ENTRY_BOX_TIME)
	elif own:
		scene.hold_huds(false)
		await wait(ENTRY_BOX_TIME)


## "A", "A and B" or "A, B and C".
func _join_names(names: PackedStringArray) -> String:
	if names.size() < 2:
		return names[0] if names.size() == 1 else ""
	var first: String = ", ".join(names.slice(0, names.size() - 1))
	return tr(&"BATTLE_NAMES_AND").format({"first": first, "last": names[names.size() - 1]})


## The camera of a Pokémon coming in as a wild battle opens: the wild one starts on its own shot
## and the view goes to the default framing (B2W2's 0x231, `btlv_scu.c`); then the view goes to the
## player's Pokémon as it comes out and back (`player_intro`; B2W2 pulls back to show the trainer
## throwing the Ball, 0x232, and this stage has no trainer). A trainer's Pokémon and the ones sent
## in later take the switch-in camera.
func _entry_shot(own: bool) -> String:
	if state.turn > 0 or foe_appear_key == &"":
		return "switch_in"
	return "player_intro" if own else "wild_intro"


func _foe_opening() -> void:
	if foe_intro.is_valid() and state.turn == 0:
		var intro: Callable = foe_intro
		foe_intro = Callable()
		await intro.call()


func _foe_going() -> void:
	if foe_leave.is_valid():
		var leave: Callable = foe_leave
		foe_leave = Callable()
		_thrown_from = scene.layout.standing_trainer() if scene.layout != null else null
		if _thrown_from != null:
			await hide_ui(false)
		_clear_gauge(scene.foe_ball_gauge)
		leave.call()


## The player's ball gauge slides in before its first Pokémon is sent out, which waits for it
## (`BtlvScu_StepPlayerSendOutSingle`: `BtlvEffect_IsBallGaugeBusy(0)`).
func _own_gauge_in() -> void:
	var gauge: TBattleBallGauge = scene.player_ball_gauge
	_own_thrower = null
	if gauge == null or not ball_states.is_valid() or speed <= 0.0 or state.turn > 0:
		return
	var states: Array[int] = ball_states.call(true)
	gauge.slide_in(states)
	_own_thrower = null
	_partner_thrower = null
	if own_intro.is_valid() and bool(own_intro.call()) and scene.layout != null:
		_own_thrower = scene.layout.near_trainer
	if partner_intro.is_valid() and bool(partner_intro.call()) and scene.layout != null:
		_partner_thrower = scene.layout.near_partner
	while gauge.is_busy():
		await get_tree().process_frame


## B2W2 takes a ball gauge away at once (`BtlvEffect_DelBallGauge`): the foe's as its first
## Pokémon is thrown, the player's once its first one is out.
func _clear_gauge(gauge: TBattleBallGauge) -> void:
	if gauge != null and gauge.visible:
		gauge.clear()


## Says `text` and sets `done[0]` once it is over, for a line shown while something else plays.
func _say_then(text: String, done: Array[bool]) -> void:
	await say(text, short_message_time)
	done[0] = true


func _send_hold() -> float:
	return trainer_send_hold if foe_leave.is_valid() else short_message_time


## Brings a Pokémon in with its `cry` (a species, empty for none): thrown by the trainer that just
## went (`TBattleEffects.send_out`, with the message window hidden; the cry as the Ball opens,
## effect 008's `PlayCry`; every Pokémon of that entry together, as 008 throws at every place),
## else the plain switch-in with the cry at once.
func _bring_in(slot: TBattleSlot, cry: String) -> void:
	var call_cry: Callable = func() -> void:
		if not cry.is_empty():
			TBw2Cries.play(cry)
	var thrower: TBattleTrainerSprite = _partner_thrower if slot.near and slot.index == 1 and _partner_thrower != null else _own_thrower
	if slot.near and thrower != null and is_instance_valid(thrower):
		var hand: Vector2 = thrower.position + own_throw_from * thrower.scale
		await effects.send_out(slot, "", call_cry, hand)
		return
	if _thrown_from != null and is_instance_valid(_thrown_from) and not slot.near:
		await effects.send_out(slot, "", call_cry)
		show_ui()
		return
	call_cry.call()
	await effects.switch_in(slot)


func _enter(slot: TBattleSlot, pending: Array[int], cry: String) -> void:
	await _bring_in(slot, cry)
	pending[0] -= 1


## A wild Pokémon as the battle opens: already there, its cry as its colours come back
## (`TBattleEffects.wild_appear`, B2W2's 0x231).
func _enter_wild(slot: TBattleSlot, pending: Array[int], cry: String) -> void:
	var call_cry: Callable = func() -> void:
		if not cry.is_empty():
			TBw2Cries.play(cry)
	await effects.wild_appear(slot, call_cry)
	pending[0] -= 1


## Hides the Pokémon of `ident` while it is out of sight (`AWAY_MOVES`), or shows it again.
func _set_away(ident: String, away: bool) -> void:
	if not away and _carried.has(ident):
		var with: String = _carried[ident]
		_carried.erase(ident)
		_set_away(with, false)
	if away:
		_away[ident] = true
	elif _away.has(ident):
		_away.erase(ident)
	else:
		return
	var slot: TBattleSlot = _slot(ident)
	if slot == null:
		return
	slot.set_gone(away)
	if not away:
		slot.set_shadow_gone(false)


## A Pokémon an animation left hidden without being away (Dragon Rush knocks its target out of the
## stage) is back when it takes the damage: B2W2's damage blink ends showing it
## (`BtlvEffect_BlinkTask`, `BLINK_SEQ_SHOW`).
func _show_hit(ident: String) -> void:
	var slot: TBattleSlot = _slot(ident)
	if slot != null and slot.gone and not _away.has(ident):
		slot.set_gone(false)
		slot.set_shadow_gone(false)


## Nobody starts a turn hidden by an animation unless it is away (a move that failed half way,
## as Sky Drop on a Pokémon too heavy to lift).
func _show_strays() -> void:
	var kept: Array[TBattleSlot] = []
	for ident: String in _away:
		kept.append(_slot(ident))
	for slot: TBattleSlot in scene.active_slots():
		if slot.gone and not kept.has(slot):
			slot.set_gone(false)
			slot.set_shadow_gone(false)


func _play_switch(event: TBattleEvent) -> void:
	var position: String = TBattleState.position_of(event.actor)
	var slot: TBattleSlot = scene.slot_for(position)
	var before: TBattleState.Mon = state.mon_at(position)
	var side: String = event.actor_side()
	var own: bool = state.is_own(side)
	if event.type != "replace" and before != null and not before.fainted and before.key != TBattleState.key_of(event.actor):
		if own:
			await say(_text(&"BATTLE_MSG_COME_BACK", {"pokemon": before.name}), short_message_time)
		else:
			await say(_text(&"BATTLE_MSG_WITHDREW", {"trainer": trainer_name(side), "pokemon": before.name}), short_message_time)
		if slot != null:
			await effects.switch_out(slot)
			if slot.hp_box != null:
				slot.hp_box.visible = false
	var wild_opening: bool = event.type == "switch" and not own and foe_appear_key != &"" and before == null and state.turn == 0
	var mon: TBattleState.Mon = state.apply(event)
	if event.type == "switch":
		if own:
			if before == null and state.turn == 0:
				await _own_gauge_in()
			if _own_thrower == null:
				await say(_text(&"BATTLE_MSG_GO", {"pokemon": mon.name}), short_message_time)
		elif wild_opening:
			pass
		elif foe_appear_key != &"":
			await say(_text(foe_appear_key, {"pokemon": mon.name}), short_message_time)
		else:
			await _foe_opening()
			var thrower: String = foe_names[0 if TBattleState.position_of(event.actor).ends_with("a") else 1] if foe_names.size() == 2 else trainer_name(side)
			await say(_text(&"BATTLE_MSG_SENT_OUT_PAIR" if foe_pair else &"BATTLE_MSG_SENT_OUT", {"trainer": thrower, "pokemon": mon.name}), _send_hold())
			await _foe_going()
	if slot != null:
		var sheet: TSpeciesSheet = scene.sheet_for(mon, slot.near)
		slot.show_mon(mon, sheet, scene.tint_for(mon, sheet.texture if sheet != null else null))
		_raid_appear(slot)
		if own and slot.hp_box != null and exp_fraction_for.is_valid():
			var fraction: float = float(exp_fraction_for.call(event.actor))
			if fraction >= 0.0:
				slot.hp_box.set_exp(fraction, 0.0)
		if event.type != "replace":
			if slot.hp_box != null:
				slot.hp_box.visible = false
			_note_effect(&"wild_appear" if wild_opening else &"switch_in", event.actor)
			var opening: bool = before == null and state.turn == 0
			if camera != null:
				camera.play_effect(_entry_shot(own) if opening else "switch_in", slot)
			if own and _own_thrower != null:
				var said: Array[bool] = [false]
				effects.player_throw(_own_thrower)
				_say_then(_text(&"BATTLE_MSG_GO", {"pokemon": mon.name}), said)
				await _bring_in(slot, mon.species if cries else "")
				_own_thrower = null
				_partner_thrower = null
				while not said[0]:
					await get_tree().process_frame
			elif wild_opening:
				var pending: Array[int] = [1]
				await _enter_wild(slot, pending, mon.species if cries else "")
			else:
				await _bring_in(slot, mon.species if cries else "")
			_thrown_from = null
			await _camera_done()
			if own:
				_clear_gauge(scene.player_ball_gauge)
			if slot.hp_box != null and slot.mon == mon and not wild_opening:
				slot.hp_box.visible = true
	if wild_opening:
		await say(_text(foe_appear_key, {"pokemon": mon.name}), short_message_time)
		if slot != null and slot.hp_box != null and slot.mon == mon:
			slot.hp_box.visible = true
	if event.type == "drag":
		await say(_text(&"BATTLE_MSG_DRAGGED", {"pokemon": name_of(event.actor)}))


## Plays the sound of the hit `position` takes: one of three, by how well the move worked on it
## (told by the `-supereffective` or `-resisted` line that came before the damage).
func _play_hit_sound(position: String) -> void:
	var kind: String = _hit_kinds.get(position, "")
	_hit_kinds.erase(position)
	var stream: AudioStream = hit_sound
	if kind == HIT_SUPER and hit_super_sound != null:
		stream = hit_super_sound
	elif kind == HIT_WEAK and hit_weak_sound != null:
		stream = hit_weak_sound
	if speed > 0.0:
		TAudio.play_ui(stream)


## Says what was held back until the hits were shown, as the games order it (the hit, then how
## well it worked): critical hits and effectiveness, naming the Pokémon when several were hit.
func _say_after_hits() -> void:
	var lines: Array[Array] = _after_hits.duplicate()
	_after_hits.clear()
	var targets: Dictionary[String, bool] = {}
	for line: Array in lines:
		targets[String(line[1])] = true
	for line: Array in lines:
		var key: StringName = line[0]
		if targets.size() > 1:
			await say(_text(StringName(String(key) + "_ON"), {"pokemon": name_of(String(line[1]))}), short_message_time)
		else:
			await say(_text(key, {}), short_message_time)


## Whether the event after the one being played is another hit of the same move (its damage).
## The move of `event` does nothing to its one target, whose answer is the next line: it is
## immune, it protected itself or its ability took the move (Volt Absorb heals, Flash Fire starts).
func _move_is_blocked(event: TBattleEvent) -> bool:
	var target: String = TBattleState.position_of(event.arg(2))
	if target.is_empty() or event.has_tag("spread"):
		return false
	var at: int = _head
	while at < _queue.size() and _queue[at].type in SILENT_LINES:
		at += 1
	if at >= _queue.size():
		return false
	var next: TBattleEvent = _queue[at]
	if not next.type in BLOCK_LINES or TBattleState.position_of(next.actor) != target:
		return false
	match next.type:
		"-immune":
			return true
		"-activate":
			return TBattleState.effect_name(next.arg(1)) in PROTECTIONS
		"-ability":
			return true
		"-start":
			return next.arg(1).begins_with("ability:")
	return next.from.begins_with("ability:")


## The ability pop-up of the Pokémon an ability's line is about (`-ability`, or a line caused by
## one: `[from] ability: ...`); it stays through the lines that follow and leaves with the next
## move, switch or turn.
func _show_ability(event: TBattleEvent) -> void:
	var holder: String = TBattleState.ability_holder(event)
	var ability: String = event.arg(1) if event.type == "-ability" else TBattleState.effect_name(event.from)
	if ability_popup_scene == null or holder.is_empty() or ability.is_empty() or scene == null:
		return
	var foe: bool = not state.is_own(holder.substr(0, 2))
	var popup: TBattleAbilityPopup = _ability_popups.get(foe) as TBattleAbilityPopup
	if popup == null:
		popup = ability_popup_scene.instantiate() as TBattleAbilityPopup
		if popup == null:
			return
		var hud: Node = scene.get_node_or_null(^"Ui/Hud")
		(hud if hud != null else scene).add_child(popup)
		_ability_popups[foe] = popup
	var mon: TBattleState.Mon = state.mon_of(holder)
	var colon: int = holder.find(": ")
	var shown_name: String = mon.name if mon != null else (holder.substr(colon + 2) if colon >= 0 else holder)
	popup.speed = speed
	await hide_ui(false)
	show_ui()
	await popup.popup(TBattleState.position_of(holder) + "|" + ability, foe, shown_name, ability, ability_popup_foe_at if foe else ability_popup_player_at)


func hide_abilities() -> void:
	for popup: TBattleAbilityPopup in _ability_popups.values():
		if is_instance_valid(popup):
			popup.dismiss()


func _next_is_direct_damage() -> bool:
	if _head >= _queue.size():
		return false
	var at: int = _head
	while at < _queue.size() and _queue[at].type in SILENT_LINES:
		at += 1
	if at >= _queue.size():
		return false
	var next: TBattleEvent = _queue[at]
	return next.type in HIT_LINES and (next.type != "-damage" or next.from.is_empty())


## The weather hurts a Pokémon, in B2W2's order (ServerControl_WeatherDamage): the line, then
## effect 095 on it (the plain hit sound as the Pokémon blinks), then its HP going down.
func _play_weather_damage(event: TBattleEvent, slot: TBattleSlot, source: String) -> void:
	await say(_text(WEATHER_DAMAGE[source], {"pokemon": name_of(event.actor)}), short_message_time)
	await hide_ui(false)
	if slot != null:
		if speed > 0.0:
			TAudio.play_ui(hit_sound)
		await effects.hit(slot)
	await _update_hp(event.actor)
	show_ui()


func _play_damage(event: TBattleEvent) -> void:
	state.apply(event)
	var slot: TBattleSlot = _slot(event.actor)
	var source: String = TBattleState.effect_name(event.from)
	if source in WEATHER_DAMAGE:
		await _play_weather_damage(event, slot, source)
		return
	if source in HURT_STATUSES:
		await _play_status(event.actor, source)
	elif event.has_tag("partiallytrapped") or TRAP_LINES.has(source):
		await _play_trap(event.actor, source)
	await hide_ui(false)
	if slot != null and event.from.is_empty():
		_play_hit_sound(TBattleState.position_of(event.actor))
		await effects.hit(slot)
	await _update_hp(event.actor)
	show_ui()
	if event.from.is_empty():
		if not _next_is_direct_damage():
			await _say_after_hits()
		return
	var shown_name: String = name_of(event.actor)
	match source:
		"brn":
			await say(_text(&"BATTLE_MSG_HURT_BRN", {"pokemon": shown_name}))
		"psn", "tox":
			await say(_text(&"BATTLE_MSG_HURT_PSN", {"pokemon": shown_name}))
		"Recoil":
			await say(_text(&"BATTLE_MSG_HURT_RECOIL", {"pokemon": shown_name}))
		"Stealth Rock":
			await say(_text(&"BATTLE_MSG_HURT_ROCKS", {"pokemon": shown_name}))
		"Sandstorm":
			await say(_text(&"BATTLE_MSG_HURT_SANDSTORM", {"pokemon": shown_name}))
		"Hail":
			await say(_text(&"BATTLE_MSG_HURT_HAIL", {"pokemon": shown_name}))
		_:
			if event.from.begins_with("item:"):
				await say(_text(&"BATTLE_MSG_HURT_ITEM", {"pokemon": shown_name, "item": source}))
			elif event.has_tag("partiallytrapped") or TRAP_LINES.has(source):
				await say(_text(&"BATTLE_MSG_HURT_BY_MOVE", {"pokemon": shown_name, "move": source}))


func _play_heal(event: TBattleEvent) -> void:
	state.apply(event)
	await hide_ui(false)
	var healed: TBattleSlot = _slot(event.actor)
	var from_bag: bool = event.from.is_empty() and event.has_tag("silent")
	if healed != null and (from_bag or not event.from.is_empty()):
		await effects.heal(healed, from_bag)
	if speed > 0.0:
		TAudio.play_ui(heal_sound)
	await _update_hp(event.actor)
	show_ui()
	if event.has_tag("silent"):
		return
	var source: String = TBattleState.effect_name(event.from)
	if event.from.begins_with("item:"):
		await say(_text(&"BATTLE_MSG_HEAL_ITEM", {"pokemon": name_of(event.actor), "item": source}))
	elif source == "drain" and not event.of.is_empty():
		await say(_text(&"BATTLE_MSG_DRAIN", {"pokemon": name_of(event.of)}))
	elif event.from.is_empty():
		await say(_text(&"BATTLE_MSG_HEAL", {"pokemon": name_of(event.actor)}), short_message_time)


## A raid's beaten foe does not sink away: it loses its Dynamax (the effect's shrink) and stays
## standing at its usual size, for the Ball that follows (`TBw2WildBattle._raid_catch`), as in
## Sword and Shield.
func _play_faint(event: TBattleEvent) -> void:
	var slot: TBattleSlot = _slot(event.actor)
	var shown_name: String = name_of(event.actor)
	state.apply(event)
	if slot != null:
		if slot.hp_box != null:
			slot.hp_box.visible = false
		_note_effect(&"faint", event.actor)
		var fainted: TBattleState.Mon = state.mon_at(TBattleState.position_of(event.actor))
		if cries and fainted != null and TBw2Cries.play(fainted.species, TBw2Cries.MODE_FAINT, faint_cry_speed) and faint_after_cry:
			await _wait_cry(fainted.species, faint_cry_speed, faint_cry_wait_limit)
		if raid and not slot.near and slot.giant:
			await _play_dynamax(slot, false, false)
		else:
			await effects.faint(slot)
			slot.clear()
	await say(_text(&"BATTLE_MSG_FAINT", {"pokemon": shown_name}))


## Waits as long as `species`' cry lasts played at `cry_speed` (at most `limit` seconds).
func _wait_cry(species: String, cry_speed: float, limit: float) -> void:
	var sound: AudioStream = TBw2Cries.stream(species)
	var seconds: float = minf(sound.get_length() / maxf(cry_speed, 0.01), limit) if sound != null else 0.0
	if seconds > 0.0:
		await get_tree().create_timer(seconds).timeout


func _play_form(event: TBattleEvent) -> void:
	var mon: TBattleState.Mon = state.apply(event)
	var slot: TBattleSlot = _slot(event.actor)
	if mon != null and slot != null and slot.mon == mon:
		slot.form_species = ""
		var sheet: TSpeciesSheet = scene.sheet_for(mon, slot.near)
		var tint: Color = scene.tint_for(mon, sheet.texture if sheet != null else null)
		if event.type == "detailschange" and _mega_follows(event.actor):
			_pending_forms[event.actor] = func() -> void: slot.set_sheet(sheet, tint)
			return
		await effects.form_change(slot, sheet, tint)
		if slot.hp_box != null:
			slot.hp_box.refresh(mon)
	if event.type == "-transform" and mon != null:
		await say(_text(&"BATTLE_MSG_TRANSFORM", {"pokemon": name_of(event.actor), "species": mon.display_species}))


## B2W2's effect of a status on its Pokémon (`TBattleEffects.status`) with its camera, as the
## Pokémon gets the status and each time the status stops its move or hurts it.
func _play_status(ident: String, status: String) -> void:
	var slot: TBattleSlot = _slot(ident)
	if slot == null:
		return
	var id: String = "psn" if status == "tox" else status
	_note_effect(&"status", ident)
	await hide_ui(false)
	if camera != null:
		camera.play_effect("status_" + id, slot)
	await effects.status(slot, id)
	await _camera_done()
	show_ui()


## B2W2's effect of the move holding the Pokémon, before the HP it takes goes down.
func _play_trap(ident: String, move: String) -> void:
	var slot: TBattleSlot = _slot(ident)
	if slot == null:
		return
	var id: String = TBattleSpriteProvider.to_id(move)
	_note_effect(&"status", ident)
	await hide_ui(false)
	if camera != null:
		camera.play_effect("trap_" + id, slot)
	await effects.trap(slot, id)
	await _camera_done()
	show_ui()


func _play_boost(event: TBattleEvent) -> void:
	state.apply(event)
	var up: bool = event.type == "-boost"
	var amount: int = int(event.arg(2, "1"))
	var slot: TBattleSlot = _slot(event.actor)
	if slot != null and amount > 0 and stat_effect_allowed(up, event.actor):
		if camera != null:
			camera.play_effect("stat_up" if up else "stat_down", slot)
		await effects.stat_change(slot, up)
		await _camera_done()
	var level: String = str(clampi(amount, 0, 3))
	var key: String = ("BATTLE_MSG_BOOST_" if up else "BATTLE_MSG_UNBOOST_") + level
	var stat: String = tr(StringName("BATTLE_STAT_" + event.arg(1).to_upper()))
	await say(_text(StringName(key), {"pokemon": name_of(event.actor), "stat": stat}))


## Plays a move's animation as B2W2 does: the message box fades out and every HP box is hidden
## (not for Transform, Mirror Move and Nature Power, which keep the HP boxes), the move's animation
## scene plays (`TBattleEffects.play_move_animation`; it moves the camera itself) or, for a move
## without one, the camera plays the move's track with the placeholder animation; then the UI
## comes back.
func play_move_animation(user: TBattleSlot, target: TBattleSlot, move_id: String, variant: int) -> void:
	_note_effect(&"move", user.mon.key if user.mon != null else "")
	await hide_ui(TBattleCamera.hides_gauges(move_id))
	if camera != null:
		await camera.wait_free()
	animation_started.emit(move_id)
	if effects.move_animation(user, move_id) != null:
		await effects.play_move_animation(user, target, move_id, variant, camera)
	else:
		if camera != null:
			camera.play_move(move_id, user, target, variant)
		await effects.move_used(user, move_id)
	await _camera_done()
	animation_finished.emit(move_id)
	show_ui()


## Fades the message box out over B2W2's 6 frames and hides the HP boxes (`gauges`).
func hide_ui(gauges: bool) -> void:
	_ui_hidden = true
	if gauges and scene.layout != null and scene.layout.hud != null:
		scene.layout.hud.visible = false
	if message_box == null or not message_box.visible:
		return
	_stop_fade()
	if speed > 0.0:
		_fade = create_tween()
		_fade.tween_property(message_box, "modulate:a", 0.0, 6.0 / 60.0 / speed)
		await _fade.finished
		_fade = null
	message_box.visible = false
	message_box.modulate.a = 1.0
	message_box.show_text("")


func show_ui() -> void:
	_ui_hidden = false
	_stop_fade()
	if scene.layout != null and scene.layout.hud != null:
		scene.layout.hud.visible = true
	if message_box != null:
		message_box.modulate.a = 1.0
		message_box.visible = true


func is_ui_hidden() -> bool:
	return _ui_hidden


## B2W2's de-duplication (`btlv_effvm.c:612`): a stat-up (or stat-down) effect on the Pokémon of
## the last effect, when that effect was the same, is skipped.
func stat_effect_allowed(up: bool, ident: String) -> bool:
	var kind: StringName = &"stat_up" if up else &"stat_down"
	var key: String = TBattleState.key_of(ident)
	if _last_effect == kind and _last_effect_actor == key:
		return false
	_note_effect(kind, ident)
	return true


## An ability popup clears the last effect (`BtlvEffect_ClearVoices`).
func clear_last_effect() -> void:
	_last_effect = &""
	_last_effect_actor = ""


func _note_effect(kind: StringName, ident: String) -> void:
	_last_effect = kind
	_last_effect_actor = TBattleState.key_of(ident) if ident.contains(":") else ident


func _focused(slot: TBattleSlot, effect: Callable) -> void:
	_note_effect(&"mechanic", slot.mon.key if slot.mon != null else "")
	if camera != null:
		await camera.focus(slot)
	await effect.call()
	if camera != null:
		await camera.release()


func _camera_done() -> void:
	if camera != null and camera.is_busy() and speed > 0.0:
		while camera.is_busy():
			await get_tree().process_frame


func _stop_fade() -> void:
	if _fade != null:
		var running: Tween = _fade
		_fade = null
		running.kill()


func _play_weather(event: TBattleEvent) -> void:
	var previous: String = state.weather
	state.apply(event)
	var weather: String = event.arg(0)
	var upkeep: bool = event.has_tag("upkeep")
	if weather == "none":
		if previous.is_empty():
			return
		effects.weather("", false)
		await say(_maybe("BATTLE_WEATHER_END_" + TBattleSpriteProvider.to_id(previous).to_upper(), {}))
		return
	await effects.weather(TBattleSpriteProvider.to_id(weather), upkeep, _stage_space())
	var prefix: String = "BATTLE_WEATHER_UPKEEP_" if upkeep else "BATTLE_WEATHER_START_"
	await say(_maybe(prefix + TBattleSpriteProvider.to_id(weather).to_upper(), {}))


## The layout on screen, where stage-wide effects are added.
func _stage_space() -> Node2D:
	var slots: Array[TBattleSlot] = scene.active_slots()
	return slots[0].get_parent() as Node2D if not slots.is_empty() else null


func _play_volatile(event: TBattleEvent) -> void:
	state.apply(event)
	var effect: String = TBattleState.effect_name(event.arg(1))
	var start: bool = event.type == "-start"
	var slot: TBattleSlot = _slot(event.actor)
	var shown_name: String = name_of(event.actor)
	if not start and (event.has_tag("partiallytrapped") or TRAP_LINES.has(effect)):
		await say(_text(&"BATTLE_MSG_FREED_FROM", {"pokemon": shown_name, "move": effect}))
		return
	match effect:
		"Dynamax":
			var gigantamax: bool = event.arg(2) == "Gmax"
			if start:
				hide_abilities()
			if start and slot != null and raid and not slot.near:
				_dynamax_resized = event.actor
				if slot.hp_box != null and slot.mon != null:
					slot.hp_box.refresh(slot.mon)
				return
			if start and state.is_own(event.actor_side()):
				await _trainer_call(dynamax_cutin_scene, _lines(gigantamax_call_keys if gigantamax and not gigantamax_call_keys.is_empty() else dynamax_call_keys))
			if slot != null and start and not slot.near and speed > 0.0:
				await _play_foe_dynamax(slot, gigantamax)
			elif slot != null:
				await _play_dynamax(slot, start, gigantamax)
				if slot.hp_box != null and slot.mon != null:
					slot.hp_box.refresh(slot.mon)
			_dynamax_resized = event.actor
			await say(_text(&"BATTLE_MSG_DYNAMAX" if start else &"BATTLE_MSG_DYNAMAX_END", {"pokemon": shown_name}))
			if start and slot != null:
				await effects.dynamax_settle(slot)
		"Attract":
			if start:
				await _play_status(event.actor, "attract")
		"confusion":
			if start:
				await _play_status(event.actor, "confusion")
			if start or not event.has_tag("silent"):
				await say(_text(&"BATTLE_MSG_CONFUSED" if start else &"BATTLE_MSG_CONFUSION_END", {"pokemon": shown_name}))
		"Substitute":
			await say(_text(&"BATTLE_MSG_SUBSTITUTE" if start else &"BATTLE_MSG_SUBSTITUTE_END", {"pokemon": shown_name}))
		"Focus Energy":
			if start:
				await say(_text(&"BATTLE_MSG_FOCUS_ENERGY", {"pokemon": shown_name}))


## Whether `move` traps its target for some turns (Showdown's `volatileStatus: partiallytrapped`).
static func _traps(move: String) -> bool:
	var data: BattleMove = BattleDex.get_move(move)
	return data != null and data.volatile_status == "partiallytrapped"


## A trainer's Pokémon Dynamaxes as it would be sent out again (see `foe_comeback`): the scene's
## Dynamax (`TBattleEffects.dynamax`) with, between the Pokémon going into its Ball and the Ball
## opening, the trainer coming back, `BATTLE_MSG_WITHDREW`, the trainer going (effect 0x239) and
## the trainer's Ball, twice as big and in the Dynamax colour (`TBattleEffects.dynamax_ball`). A foe
## with no trainer on the stage (`foe_comeback` empty: another player) only gets that Ball.
func _play_foe_dynamax(slot: TBattleSlot, gigantamax: bool) -> void:
	var side: String = slot.mon.side if slot.mon != null else "p2"
	var shown_name: String = slot.mon.name if slot.mon != null else ""
	var comeback: Callable = func() -> bool:
		if not foe_comeback.is_valid():
			await effects.dynamax_ball(slot)
			return true
		await foe_comeback.call()
		var hidden: float = message_box.modulate.a if message_box != null else 1.0
		if message_box != null:
			message_box.modulate.a = 1.0
		await say(_text(&"BATTLE_MSG_WITHDREW", {"trainer": trainer_name(side), "pokemon": shown_name}), short_message_time)
		if message_box != null:
			message_box.show_text("", true)
			message_box.modulate.a = hidden
		if foe_comeback_leave.is_valid():
			await foe_comeback_leave.call()
		await effects.dynamax_ball(slot)
		return true
	await _play_dynamax(slot, true, gigantamax, comeback)


## A raid's foe comes out giant (see `raid`); its HP box takes the raid plate.
func _raid_appear(slot: TBattleSlot) -> void:
	var mon: TBattleState.Mon = slot.mon
	if not raid or slot.near or mon == null:
		return
	mon.dynamaxed = true
	var sheet: TSpeciesSheet = null
	if raid_gigantamax:
		var base: String = mon.display_species if not mon.display_species.is_empty() else mon.species
		var form: String = base if base.ends_with("-Gmax") else base + "-Gmax"
		sheet = scene.sheet_for(mon, false, form)
		slot.form_species = form
	effects.dynamax_at_once(slot, sheet, scene.tint_for(mon, sheet.texture if sheet != null else null), raid_gigantamax)
	if slot.hp_box != null:
		slot.hp_box.refresh(mon)


## Dynamax grows the Pokémon; Gigantamax (`-start|...|Dynamax|Gmax`, Showdown sends no
## `detailschange`) also shows the `<species>-Gmax` sheet until the Dynamax ends, as NoomEngine does.
func _play_dynamax(slot: TBattleSlot, start: bool, gigantamax: bool, between: Callable = Callable()) -> void:
	var mon: TBattleState.Mon = slot.mon
	if start and gigantamax and mon != null:
		var base: String = mon.display_species if not mon.display_species.is_empty() else mon.species
		if not base.ends_with("-Gmax"):
			var form: String = base + "-Gmax"
			var sheet: TSpeciesSheet = scene.sheet_for(mon, slot.near, form)
			await effects.dynamax(slot, true, sheet, scene.tint_for(mon, sheet.texture if sheet != null else null), true, between)
			slot.form_species = form
			return
	if not start and mon != null and not slot.form_species.is_empty():
		slot.form_species = ""
		var own: TSpeciesSheet = scene.sheet_for(mon, slot.near)
		await effects.dynamax(slot, false, own, scene.tint_for(mon, own.texture if own != null else null))
		return
	await effects.dynamax(slot, start, null, Color.WHITE, false, between)


## The trainer's band slides in under the message box, the trainer says each line and the band
## leaves. At speed 0 only the messages are recorded.
func _trainer_call(cutin_scene: PackedScene, lines: PackedStringArray) -> void:
	if lines.is_empty():
		return
	var cutin: TBattleCutin = null
	if cutin_scene != null and speed > 0.0 and message_box != null:
		cutin = cutin_scene.instantiate() as TBattleCutin
	if cutin != null:
		var hud: Node = message_box.get_parent()
		hud.add_child(cutin)
		hud.move_child(cutin, message_box.get_index())
		cutin.speed = speed
		await cutin.show_in()
	for line: String in lines:
		await say(line)
	if cutin != null:
		await cutin.hide_out()


func _lines(keys: Array[StringName]) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for key: StringName in keys:
		lines.append(tr(key))
	return lines


## A Mega Evolution or a Primal Reversion: camera on the Pokémon, the transition (`effect` is
## `effects.mega` or `effects.primal`) with the kept sprite change, the HP box, the message, and
## the light back.
func _play_transition(event: TBattleEvent, effect: Callable, message: StringName) -> void:
	var slot: TBattleSlot = _slot(event.actor)
	var swap: Callable = _pending_forms.get(event.actor, Callable())
	_pending_forms.erase(event.actor)
	if slot != null:
		_note_effect(&"mechanic", slot.mon.key if slot.mon != null else "")
		if camera != null:
			await camera.focus(slot)
		await effect.call(slot, swap)
	elif swap.is_valid():
		swap.call()
	_refresh_box(event.actor)
	await say(_text(message, {"pokemon": name_of(event.actor)}))
	if slot != null:
		await effects.mega_end(slot)
		if camera != null:
			await camera.release()


## Showdown sends a Mega Evolution or a Primal Reversion as `detailschange` followed by `-mega` or
## `-primal`: the sprite change then waits for the transition, which makes it under its light.
func _mega_follows(actor: String) -> bool:
	if _head >= _queue.size():
		return false
	var next: TBattleEvent = _queue[_head]
	return (next.type == "-mega" or next.type == "-primal") and next.actor == actor


func _update_hp(ident: String) -> void:
	var mon: TBattleState.Mon = state.mon_of(ident)
	var slot: TBattleSlot = _slot(ident)
	if mon == null or slot == null or slot.hp_box == null or slot.mon != mon:
		return
	slot.hp_box.refresh(mon)
	await slot.hp_box.set_hp(mon.hp, mon.max_hp, hp_time / speed if speed > 0.0 else 0.0)


func _refresh_box(ident: String) -> void:
	var mon: TBattleState.Mon = state.mon_of(ident)
	var slot: TBattleSlot = _slot(ident)
	if mon != null and slot != null and slot.hp_box != null and slot.mon == mon:
		slot.hp_box.refresh(mon)


func _slot(ident: String) -> TBattleSlot:
	if ident.is_empty():
		return null
	return scene.slot_for(TBattleState.position_of(ident))


func _cant_text(event: TBattleEvent) -> String:
	var shown_name: String = name_of(event.actor)
	match event.arg(1):
		"par":
			return _text(&"BATTLE_MSG_CANT_PAR", {"pokemon": shown_name})
		"slp":
			return _text(&"BATTLE_MSG_CANT_SLP", {"pokemon": shown_name})
		"frz":
			return _text(&"BATTLE_MSG_CANT_FRZ", {"pokemon": shown_name})
		"flinch":
			return _text(&"BATTLE_MSG_CANT_FLINCH", {"pokemon": shown_name})
		"recharge":
			return _text(&"BATTLE_MSG_CANT_RECHARGE", {"pokemon": shown_name})
	return _text(&"BATTLE_MSG_CANT", {"pokemon": shown_name})


func _cure_text(ident: String, status: String) -> String:
	var shown_name: String = name_of(ident)
	match status:
		"slp":
			return _text(&"BATTLE_MSG_WOKE", {"pokemon": shown_name})
		"frz":
			return _text(&"BATTLE_MSG_THAWED", {"pokemon": shown_name})
	return _text(&"BATTLE_MSG_CURE", {"pokemon": shown_name, "status": tr(StringName("BATTLE_STATUS_" + status.to_upper()))})


## The name a message uses for a Pokémon: its own name on this client's side, "the opposing ..."
## on the other.
func name_of(ident: String) -> String:
	var mon: TBattleState.Mon = state.mon_of(ident)
	var colon: int = ident.find(": ")
	var shown_name: String = mon.name if mon != null else (ident.substr(colon + 2) if colon >= 0 else ident)
	if state.is_own(ident.substr(0, 2)):
		return shown_name
	return tr(foe_name_key).format({"name": shown_name})


## A shared side's player name ("Nate & Rosa", as Showdown has it) with the translated connector
## (`BATTLE_TEAM_NAMES`: "Nate y Rosa").
func team_name(player: String) -> String:
	var names: PackedStringArray = player.split(TEAM_JOINER)
	if names.size() != 2:
		return player
	return _text(&"BATTLE_TEAM_NAMES", {"a": names[0], "b": names[1]})


func trainer_name(side: String) -> String:
	var shown_name: String = state.players.get(side, "")
	return shown_name if not shown_name.is_empty() else tr(&"BATTLE_OPPONENT")


func _text(key: StringName, values: Dictionary) -> String:
	return tr(key).format(TPokemonText.with_move(values))


func _maybe(key: String, values: Dictionary) -> String:
	var text: String = tr(StringName(key))
	return "" if text == key else text.format(TPokemonText.with_move(values))


## The language's contractions applied to a line, from the text `BATTLE_TEXT_CONTRACTIONS`
## ("from=to" pairs split by ";", whole words, also with a capital first letter): Spanish joins
## "de el" and "a el" ("de el Kyogre salvaje" is "del Kyogre salvaje"). English has "none" (a rule
## without "=" does nothing).
static func contract(text: String) -> String:
	var rules: String = TranslationServer.translate(&"BATTLE_TEXT_CONTRACTIONS")
	if rules.is_empty() or rules == "BATTLE_TEXT_CONTRACTIONS":
		return text
	var result: String = text
	for rule: String in rules.split(";", false):
		var parts: PackedStringArray = rule.split("=")
		if parts.size() != 2 or parts[0].is_empty():
			continue
		for pair: PackedStringArray in [parts, PackedStringArray([capitalize_first(parts[0]), capitalize_first(parts[1])])]:
			var pattern: RegEx = RegEx.create_from_string("(?<![\\p{L}])" + _regex_escape(pair[0]) + "(?![\\p{L}])")
			result = pattern.sub(result, pair[1], true)
	return result


static func _regex_escape(text: String) -> String:
	var escaped: String = ""
	for letter: String in text:
		escaped += ("\\" + letter) if "\\^$.|?*+()[]{}".contains(letter) else letter
	return escaped


static func capitalize_first(text: String) -> String:
	for i: int in text.length():
		var letter: String = text[i]
		if letter.to_upper() != letter.to_lower():
			return text.substr(0, i) + letter.to_upper() + text.substr(i + 1)
	return text
