class_name TBattlePresenter
extends Node
## Plays a battle's events as a timeline: each event updates `state`, then shows itself (a message
## built from translation keys, an HP bar tween, a switch, a faint, an effect) and the next one waits
## until it is done. `speed` scales every duration; 0 plays everything at once (tests, replays).
## Events that arrive while playing are queued. `idle` is emitted when the queue runs out.

signal idle
signal event_played(event: TBattleEvent)
signal message_shown(text: String)
signal turn_started(turn: int)
signal layout_needed(per_side: int)

@export var scene: TBattleScene
@export var effects: TBattleEffects
@export var message_box: TBattleMessageBox
@export var clock: Timer
@export var message_time: float = 1.1
@export var short_message_time: float = 0.7
@export var hp_time: float = 0.6
## Duration multiplier: 2 plays twice as fast, 0 skips every wait.
@export var speed: float = 1.0:
	set(value):
		speed = value
		if effects != null:
			effects.speed = value

var state: TBattleState = TBattleState.new()
var messages: PackedStringArray = PackedStringArray()

var _queue: Array[TBattleEvent] = []
var _head: int = 0
var _running: bool = false


func _ready() -> void:
	if effects != null:
		effects.speed = speed


func reset(viewer: String) -> void:
	state = TBattleState.new(viewer)
	messages.clear()
	_queue.clear()
	_head = 0


func enqueue(events: Array[TBattleEvent]) -> void:
	_queue.append_array(events)
	if not _running:
		_run()


func is_busy() -> bool:
	return _running or _head < _queue.size()


func skip() -> void:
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
	var sentence: String = capitalize_first(text)
	messages.append(sentence)
	if message_box != null:
		message_box.show_text(sentence)
	message_shown.emit(sentence)
	await wait(message_time if hold < 0.0 else hold)


func _run() -> void:
	_running = true
	while _head < _queue.size():
		var event: TBattleEvent = _queue[_head]
		_head += 1
		await play(event)
		event_played.emit(event)
	_queue.clear()
	_head = 0
	_running = false
	idle.emit()


## Shows one event. Override in a subclass to change how an event plays; call `super` for the rest.
func play(event: TBattleEvent) -> void:
	match event.type:
		"gametype":
			state.apply(event)
			layout_needed.emit(state.active_per_side)
		"switch", "drag", "replace":
			await _play_switch(event)
		"move":
			state.apply(event)
			var user: TBattleSlot = _slot(event.actor)
			await say(_text(&"BATTLE_MSG_MOVE", {"pokemon": name_of(event.actor), "move": event.arg(1)}), short_message_time)
			if user != null and not event.has_tag("still"):
				await effects.move_used(user, TBattleSpriteProvider.to_id(event.arg(1)))
		"-damage":
			await _play_damage(event)
		"-heal":
			await _play_heal(event)
		"-sethp":
			state.apply(event)
			await _update_hp(event.actor)
		"faint":
			await _play_faint(event)
		"detailschange", "-formechange", "-transform":
			await _play_form(event)
		"-status":
			state.apply(event)
			_refresh_box(event.actor)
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
			await say(_text(&"BATTLE_MSG_SUPER", {}), short_message_time)
		"-resisted":
			await say(_text(&"BATTLE_MSG_RESISTED", {}), short_message_time)
		"-immune":
			await say(_text(&"BATTLE_MSG_IMMUNE", {"pokemon": name_of(event.actor)}))
		"-crit":
			await say(_text(&"BATTLE_MSG_CRIT", {}), short_message_time)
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
			await say(_cant_text(event))
		"-weather":
			await _play_weather(event)
		"-fieldstart", "-fieldend":
			state.apply(event)
			var field: String = TBattleState.effect_name(event.arg(0))
			effects.field(TBattleSpriteProvider.to_id(field), event.type == "-fieldstart")
			var prefix: String = "BATTLE_FIELD_START_" if event.type == "-fieldstart" else "BATTLE_FIELD_END_"
			var known: String = _maybe(prefix + TBattleSpriteProvider.to_id(field).to_upper(), {})
			if known.is_empty():
				known = _text(&"BATTLE_MSG_EFFECT_START" if event.type == "-fieldstart" else &"BATTLE_MSG_EFFECT_END", {"effect": field})
			await say(known)
		"-sidestart", "-sideend":
			var own: bool = state.is_own(event.arg(0).substr(0, 2))
			var key: String = ("BATTLE_MSG_SIDE_START_" if event.type == "-sidestart" else "BATTLE_MSG_SIDE_END_") + ("OWN" if own else "FOE")
			await say(_text(StringName(key), {"effect": TBattleState.effect_name(event.arg(1))}))
		"-start", "-end":
			await _play_volatile(event)
		"-activate", "-singleturn":
			var activated: String = TBattleState.effect_name(event.arg(1))
			if activated == "Protect" or activated == "Max Guard" or activated == "Detect":
				await say(_text(&"BATTLE_MSG_PROTECT", {"pokemon": name_of(event.actor)}))
		"-ability":
			await say(_text(&"BATTLE_MSG_ABILITY", {"pokemon": name_of(event.actor), "ability": event.arg(1)}), short_message_time)
		"-enditem":
			if event.has_tag("eat"):
				await say(_text(&"BATTLE_MSG_ATE", {"pokemon": name_of(event.actor), "item": event.arg(1)}))
			elif not event.has_tag("silent"):
				await say(_text(&"BATTLE_MSG_ENDITEM", {"pokemon": name_of(event.actor), "item": event.arg(1)}))
		"-prepare":
			await say(_text(&"BATTLE_MSG_PREPARE", {"pokemon": name_of(event.actor), "move": event.arg(1)}))
		"-mega":
			state.apply(event)
			_refresh_box(event.actor)
			var mega_slot: TBattleSlot = _slot(event.actor)
			if mega_slot != null:
				await effects.mega(mega_slot)
			await say(_text(&"BATTLE_MSG_MEGA", {"pokemon": name_of(event.actor)}))
		"-primal":
			state.apply(event)
			_refresh_box(event.actor)
			var primal_slot: TBattleSlot = _slot(event.actor)
			if primal_slot != null:
				await effects.primal(primal_slot)
			await say(_text(&"BATTLE_MSG_PRIMAL", {"pokemon": name_of(event.actor)}))
		"-burst":
			state.apply(event)
			_refresh_box(event.actor)
			var burst_slot: TBattleSlot = _slot(event.actor)
			if burst_slot != null:
				await effects.ultra_burst(burst_slot)
			await say(_text(&"BATTLE_MSG_ULTRA_BURST", {"pokemon": name_of(event.actor)}))
		"-zpower":
			var z_slot: TBattleSlot = _slot(event.actor)
			if z_slot != null:
				await effects.z_power(z_slot)
			await say(_text(&"BATTLE_MSG_ZPOWER", {"pokemon": name_of(event.actor)}))
		"-terastallize":
			state.apply(event)
			_refresh_box(event.actor)
			var tera_slot: TBattleSlot = _slot(event.actor)
			if tera_slot != null:
				await effects.terastallize(tera_slot, scene.type_color(event.arg(1)))
			await say(_text(&"BATTLE_MSG_TERA", {"pokemon": name_of(event.actor), "type": tr(StringName("BATTLE_TYPE_" + event.arg(1).to_upper()))}))
		"message", "-message":
			await say(event.arg(0))
		"turn":
			state.apply(event)
			turn_started.emit(state.turn)
		"win":
			state.apply(event)
			await say(_text(&"BATTLE_MSG_WIN", {"trainer": event.arg(0)}))
		"tie":
			state.apply(event)
			await say(_text(&"BATTLE_MSG_TIE", {}))
		"player":
			state.apply(event)
		_:
			state.apply(event)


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
	var mon: TBattleState.Mon = state.apply(event)
	if event.type == "switch":
		if own:
			await say(_text(&"BATTLE_MSG_GO", {"pokemon": mon.name}), short_message_time)
		else:
			await say(_text(&"BATTLE_MSG_SENT_OUT", {"trainer": trainer_name(side), "pokemon": mon.name}), short_message_time)
	if slot != null:
		var sheet: TSpeciesSheet = scene.sheet_for(mon, slot.near)
		slot.show_mon(mon, sheet, scene.tint_for(mon, sheet.texture if sheet != null else null))
		if event.type != "replace":
			await effects.switch_in(slot)
	if event.type == "drag":
		await say(_text(&"BATTLE_MSG_DRAGGED", {"pokemon": name_of(event.actor)}))


func _play_damage(event: TBattleEvent) -> void:
	state.apply(event)
	var slot: TBattleSlot = _slot(event.actor)
	var source: String = TBattleState.effect_name(event.from)
	if slot != null and event.from.is_empty():
		await effects.hit(slot)
	await _update_hp(event.actor)
	if event.from.is_empty():
		return
	var name: String = name_of(event.actor)
	match source:
		"brn":
			await say(_text(&"BATTLE_MSG_HURT_BRN", {"pokemon": name}))
		"psn", "tox":
			await say(_text(&"BATTLE_MSG_HURT_PSN", {"pokemon": name}))
		"Recoil":
			await say(_text(&"BATTLE_MSG_HURT_RECOIL", {"pokemon": name}))
		"Stealth Rock":
			await say(_text(&"BATTLE_MSG_HURT_ROCKS", {"pokemon": name}))
		"Sandstorm":
			await say(_text(&"BATTLE_MSG_HURT_SANDSTORM", {"pokemon": name}))
		"Hail":
			await say(_text(&"BATTLE_MSG_HURT_HAIL", {"pokemon": name}))
		_:
			if event.from.begins_with("item:"):
				await say(_text(&"BATTLE_MSG_HURT_ITEM", {"pokemon": name, "item": source}))


func _play_heal(event: TBattleEvent) -> void:
	state.apply(event)
	await _update_hp(event.actor)
	if event.has_tag("silent"):
		return
	var source: String = TBattleState.effect_name(event.from)
	if event.from.begins_with("item:"):
		await say(_text(&"BATTLE_MSG_HEAL_ITEM", {"pokemon": name_of(event.actor), "item": source}))
	elif source == "drain" and not event.of.is_empty():
		await say(_text(&"BATTLE_MSG_DRAIN", {"pokemon": name_of(event.of)}))
	elif event.from.is_empty():
		await say(_text(&"BATTLE_MSG_HEAL", {"pokemon": name_of(event.actor)}), short_message_time)


func _play_faint(event: TBattleEvent) -> void:
	var slot: TBattleSlot = _slot(event.actor)
	var name: String = name_of(event.actor)
	state.apply(event)
	if slot != null:
		await effects.faint(slot)
		slot.clear()
	await say(_text(&"BATTLE_MSG_FAINT", {"pokemon": name}))


func _play_form(event: TBattleEvent) -> void:
	var mon: TBattleState.Mon = state.apply(event)
	var slot: TBattleSlot = _slot(event.actor)
	if mon != null and slot != null and slot.mon == mon:
		slot.form_species = ""
		var sheet: TSpeciesSheet = scene.sheet_for(mon, slot.near)
		await effects.form_change(slot, sheet, scene.tint_for(mon, sheet.texture if sheet != null else null))
		if slot.hp_box != null:
			slot.hp_box.refresh(mon)
	if event.type == "-transform" and mon != null:
		await say(_text(&"BATTLE_MSG_TRANSFORM", {"pokemon": name_of(event.actor), "species": mon.display_species}))


func _play_boost(event: TBattleEvent) -> void:
	state.apply(event)
	var up: bool = event.type == "-boost"
	var amount: int = int(event.arg(2, "1"))
	var slot: TBattleSlot = _slot(event.actor)
	if slot != null and amount > 0:
		await effects.stat_change(slot, up)
	var level: String = str(clampi(amount, 0, 3))
	var key: String = ("BATTLE_MSG_BOOST_" if up else "BATTLE_MSG_UNBOOST_") + level
	var stat: String = tr(StringName("BATTLE_STAT_" + event.arg(1).to_upper()))
	await say(_text(StringName(key), {"pokemon": name_of(event.actor), "stat": stat}))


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
	effects.weather(TBattleSpriteProvider.to_id(weather), upkeep)
	var prefix: String = "BATTLE_WEATHER_UPKEEP_" if upkeep else "BATTLE_WEATHER_START_"
	await say(_maybe(prefix + TBattleSpriteProvider.to_id(weather).to_upper(), {}))


func _play_volatile(event: TBattleEvent) -> void:
	state.apply(event)
	var effect: String = TBattleState.effect_name(event.arg(1))
	var start: bool = event.type == "-start"
	var slot: TBattleSlot = _slot(event.actor)
	var name: String = name_of(event.actor)
	match effect:
		"Dynamax":
			if slot != null:
				await _play_dynamax(slot, start, event.arg(2) == "Gmax")
				if slot.hp_box != null and slot.mon != null:
					slot.hp_box.refresh(slot.mon)
			await say(_text(&"BATTLE_MSG_DYNAMAX" if start else &"BATTLE_MSG_DYNAMAX_END", {"pokemon": name}))
		"confusion":
			if start or not event.has_tag("silent"):
				await say(_text(&"BATTLE_MSG_CONFUSED" if start else &"BATTLE_MSG_CONFUSION_END", {"pokemon": name}))
		"Substitute":
			await say(_text(&"BATTLE_MSG_SUBSTITUTE" if start else &"BATTLE_MSG_SUBSTITUTE_END", {"pokemon": name}))


## Dynamax grows the Pokémon; Gigantamax (`-start|...|Dynamax|Gmax`, Showdown sends no
## `detailschange`) also shows the `<species>-Gmax` sheet until the Dynamax ends, as NoomEngine does.
func _play_dynamax(slot: TBattleSlot, start: bool, gigantamax: bool) -> void:
	var mon: TBattleState.Mon = slot.mon
	if start and gigantamax and mon != null:
		var base: String = mon.display_species if not mon.display_species.is_empty() else mon.species
		if not base.ends_with("-Gmax"):
			var form: String = base + "-Gmax"
			var sheet: TSpeciesSheet = scene.sheet_for(mon, slot.near, form)
			await effects.dynamax(slot, true, sheet, scene.tint_for(mon, sheet.texture if sheet != null else null))
			slot.form_species = form
			return
	if not start and mon != null and not slot.form_species.is_empty():
		slot.form_species = ""
		var own: TSpeciesSheet = scene.sheet_for(mon, slot.near)
		await effects.dynamax(slot, false, own, scene.tint_for(mon, own.texture if own != null else null))
		return
	await effects.dynamax(slot, start)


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
	var name: String = name_of(event.actor)
	match event.arg(1):
		"par":
			return _text(&"BATTLE_MSG_CANT_PAR", {"pokemon": name})
		"slp":
			return _text(&"BATTLE_MSG_CANT_SLP", {"pokemon": name})
		"frz":
			return _text(&"BATTLE_MSG_CANT_FRZ", {"pokemon": name})
		"flinch":
			return _text(&"BATTLE_MSG_CANT_FLINCH", {"pokemon": name})
		"recharge":
			return _text(&"BATTLE_MSG_CANT_RECHARGE", {"pokemon": name})
	return _text(&"BATTLE_MSG_CANT", {"pokemon": name})


func _cure_text(ident: String, status: String) -> String:
	var name: String = name_of(ident)
	match status:
		"slp":
			return _text(&"BATTLE_MSG_WOKE", {"pokemon": name})
		"frz":
			return _text(&"BATTLE_MSG_THAWED", {"pokemon": name})
	return _text(&"BATTLE_MSG_CURE", {"pokemon": name, "status": tr(StringName("BATTLE_STATUS_" + status.to_upper()))})


## The name a message uses for a Pokémon: its own name on this client's side, "the opposing ..."
## on the other.
func name_of(ident: String) -> String:
	var mon: TBattleState.Mon = state.mon_of(ident)
	var colon: int = ident.find(": ")
	var name: String = mon.name if mon != null else (ident.substr(colon + 2) if colon >= 0 else ident)
	if state.is_own(ident.substr(0, 2)):
		return name
	return tr(&"BATTLE_FOE_NAME").format({"name": name})


func trainer_name(side: String) -> String:
	var name: String = state.players.get(side, "")
	return name if not name.is_empty() else tr(&"BATTLE_OPPONENT")


func _text(key: StringName, values: Dictionary) -> String:
	return tr(key).format(values)


func _maybe(key: String, values: Dictionary) -> String:
	var text: String = tr(StringName(key))
	return "" if text == key else text.format(values)


static func capitalize_first(text: String) -> String:
	for i: int in text.length():
		var letter: String = text[i]
		if letter.to_upper() != letter.to_lower():
			return text.substr(0, i) + letter.to_upper() + text.substr(i + 1)
	return text
