class_name TBattleSession
extends RefCounted
## One battle on this machine. It owns a `TBattleBackend` and drives it on a worker thread, so a turn
## never blocks a frame. Choices are queued in order; computer seats are answered on the worker;
## what the backend produces comes back on the main thread (each frame, or on `poll()`), every
## event filtered with `seen_by(side)` for each seat and each request sent to its own seat only.
## `record` keeps the setup and the ordered inputs, enough to replay the battle.
##
## Seats: `client(side)` gives the `TBattleLocalClient` of a local seat (two of them = hot-seat);
## AI seats use `set_ai` or a `TBattleRandomAI` seeded from the battle seed; remote seats are fed
## by `TBattleNet` through the `side_*` signals.
##
## Partners: when two players share a doubles side (`TBattleSetup.team_vs_ai`), each partner is a
## seat of its own ("p1a", "p1b") wherever a seat is named: `client`, `choose`, `undo`, `forfeit`
## and the `side_*` signals. Both get every event their side may see; each gets the side's request
## reduced to its slots (`TBattlePartners`), and the session sends the simulator one merged choice
## once both have chosen. `hand_to_ai` gives a partner's seat to the computer for the rest of the
## battle, `choose_for` answers one request for it.

signal side_events(side: String, events: Array[TBattleEvent])
signal public_events(events: Array[TBattleEvent])
signal side_request(side: String, request: TBattleRequest)
signal side_rejected(side: String, message: String)
signal waiting_changed(side: String, waiting: bool)
signal ended(winner: String, reason: String)

enum State { IDLE, RUNNING, ENDED }

const REASON_FINISHED: String = ""
const REASON_FORFEIT: String = "BATTLE_END_FORFEIT"
const REASON_CANCELLED: String = "BATTLE_END_CANCELLED"
const REJECT_STALE: String = "BATTLE_REJECT_STALE"
const REJECT_MALFORMED: String = "BATTLE_REJECT_MALFORMED"
const REJECT_NOT_RUNNING: String = "BATTLE_REJECT_NOT_RUNNING"
const REJECT_NOT_YOUR_SLOT: String = "BATTLE_REJECT_NOT_YOUR_SLOT"
const REJECT_NOT_YOUR_POKEMON: String = "BATTLE_REJECT_NOT_YOUR_POKEMON"
const REJECT_MECHANIC_TAKEN: String = "BATTLE_REJECT_MECHANIC_TAKEN"
const MAX_CHOICE_LENGTH: int = 128

## Builds the backend when none is given to the constructor; when not set, a `TShowdownEngine`.
static var backend_factory: Callable = Callable()

var setup: TBattleSetup
var record: TBattleRecord
var state: State = State.IDLE
var winner: String = ""
var end_reason: String = ""
var turn: int = 0

var _core: Core
var _thread: Thread
var _ais: Dictionary[String, TBattleAI] = {}
var _clients: Dictionary[String, WeakRef] = {}
var _requests: Dictionary[String, TBattleRequest] = {}
var _waiting: Dictionary[String, bool] = {}
var _ai_seats: Dictionary[String, bool] = {}
var _hooked_tree: SceneTree


class Batch:
	extends RefCounted
	var events: Array[TBattleEvent] = []
	var requests: Array[TBattleRequest] = []
	var request_seats: PackedStringArray = PackedStringArray()
	var rejected_sides: PackedStringArray = PackedStringArray()
	var rejected_messages: PackedStringArray = PackedStringArray()
	var accepted: PackedStringArray = PackedStringArray()
	var undone: PackedStringArray = PackedStringArray()
	var inputs: PackedStringArray = PackedStringArray()
	var turn: int = 0
	var ended: bool = false
	var winner: String = ""
	var reason: String = ""
	var raw_log: PackedStringArray = PackedStringArray()
	var finished: bool = false


class Command:
	extends RefCounted
	enum Kind { START, CHOOSE, UNDO, FORFEIT, TAKE_OVER, CHOOSE_FOR }
	var kind: Kind = Kind.START
	var side: String = ""
	var text: String = ""
	var rqid: int = -1
	var ai: TBattleAI


class Core:
	extends RefCounted
	var backend: TBattleBackend
	var setup: TBattleSetup
	var ais: Dictionary[String, TBattleAI] = {}
	var partners: Dictionary[String, TBattlePartners] = {}
	var stand_in: TBattleAI
	var mutex: Mutex = Mutex.new()
	var semaphore: Semaphore = Semaphore.new()
	var commands: Array[Command] = []
	var outbox: Array[Batch] = []
	var stopping: bool = false
	var _batch: Batch = Batch.new()
	var _ended: bool = false
	var _rqids: Dictionary[String, int] = {}
	var _requests: Dictionary[String, TBattleRequest] = {}
	var _pending_ai: PackedStringArray = PackedStringArray()
	var _rejected_now: Dictionary[String, String] = {}
	var _flush_sides: PackedStringArray = PackedStringArray()
	var _once: Dictionary[String, bool] = {}
	var _retry: Dictionary[String, bool] = {}

	func post(command: Command) -> void:
		mutex.lock()
		commands.append(command)
		mutex.unlock()
		semaphore.post()

	func stop() -> void:
		mutex.lock()
		stopping = true
		mutex.unlock()
		semaphore.post()

	func take() -> Array[Batch]:
		mutex.lock()
		var result: Array[Batch] = outbox
		outbox = []
		mutex.unlock()
		return result

	func run() -> void:
		backend.update.connect(_on_update)
		backend.request.connect(_on_request)
		backend.choice_rejected.connect(_on_rejected)
		backend.ended.connect(_on_ended)
		while true:
			semaphore.wait()
			mutex.lock()
			var quit: bool = stopping
			var command: Command = null if quit or commands.is_empty() else commands.pop_front()
			mutex.unlock()
			if quit:
				break
			if command == null:
				continue
			_batch = Batch.new()
			_execute(command)
			_drive_ai()
			_batch.turn = backend.turn()
			if _ended:
				_batch.raw_log = backend.raw_log()
			_push(_batch)
			if _ended:
				break
		backend.update.disconnect(_on_update)
		backend.request.disconnect(_on_request)
		backend.choice_rejected.disconnect(_on_rejected)
		backend.ended.disconnect(_on_ended)
		var last: Batch = Batch.new()
		last.finished = true
		_push(last)

	func _push(batch: Batch) -> void:
		mutex.lock()
		outbox.append(batch)
		mutex.unlock()

	func _execute(command: Command) -> void:
		match command.kind:
			Command.Kind.START:
				backend.start(setup.format, setup.teams, setup.battle_seed, setup.backend_options())
			Command.Kind.CHOOSE:
				var side: String = TBattleSetup.side_of(command.side)
				if command.rqid >= 0 and _rqids.get(side, -1) != command.rqid:
					_reject_seat(command.side, REJECT_STALE)
					return
				var group: TBattlePartners = partners.get(side)
				if group != null:
					var error: String = REJECT_NOT_YOUR_SLOT if command.side == side else group.submit(command.side, command.text)
					if not error.is_empty():
						_reject_seat(command.side, error)
						return
					_batch.accepted.append(command.side)
					_flush(group)
					return
				if _play(command.side, command.text):
					_batch.accepted.append(command.side)
			Command.Kind.UNDO:
				var group: TBattlePartners = partners.get(TBattleSetup.side_of(command.side))
				if group != null:
					var held: int = group.withdraw(command.side)
					if held == 0:
						return
					if held == 2:
						backend.undo(group.side)
						_batch.inputs.append(">%s undo" % group.side)
					_batch.undone.append(command.side)
					return
				backend.undo(command.side)
				_batch.inputs.append(">%s undo" % command.side)
				_batch.undone.append(command.side)
			Command.Kind.FORFEIT:
				_forfeit(command.side, command.text)
			Command.Kind.TAKE_OVER, Command.Kind.CHOOSE_FOR:
				if command.kind == Command.Kind.TAKE_OVER:
					ais[command.side] = command.ai
				else:
					_once[command.side] = true
				var group: TBattlePartners = partners.get(TBattleSetup.side_of(command.side))
				if group != null:
					if group.owes(command.side) and not group.parts.has(command.side):
						_pending_ai.append(command.side)
				elif backend.is_waiting_for(command.side):
					_pending_ai.append(command.side)

	func _play(side: String, choice: String) -> bool:
		if _ended:
			return false
		_rejected_now.erase(side)
		backend.choose(side, choice)
		if _rejected_now.has(side):
			return false
		_batch.inputs.append(">%s %s" % [side, choice])
		return true

	func _reject_seat(seat: String, message: String) -> void:
		_batch.rejected_sides.append(seat)
		_batch.rejected_messages.append(message)

	func _flush(group: TBattlePartners) -> void:
		if _ended or not group.ready():
			return
		var choice: String = group.merged()
		var seats: PackedStringArray = group.contributors()
		var asked: TBattleRequest = group.request
		var saved: Array = group.save_order()
		group.on_accepted(choice)
		if _play(group.side, choice):
			return
		var message: String = _rejected_now.get(group.side, "")
		if group.request == asked:
			group.restore_order(saved)
			group.on_rejected()
		for seat: String in seats:
			if ais.has(seat):
				_retry[seat] = true
				_pending_ai.append(seat)
			else:
				_reject_seat(seat, message)

	func _answer_partner(group: TBattlePartners, seat: String) -> void:
		var reduced: TBattleRequest = group.reduced.get(seat)
		if reduced == null or not group.owes(seat) or group.parts.has(seat):
			return
		var ai: TBattleAI = ais.get(seat, stand_in)
		var choice: String = "default" if _retry.has(seat) else ai.choose(reduced)
		_retry.erase(seat)
		if not ais.has(seat):
			_once.erase(seat)
			_batch.accepted.append(seat)
		if not group.submit(seat, choice).is_empty():
			group.submit(seat, "default")
		_flush(group)

	func _forfeit(side: String, reason: String) -> void:
		if _ended:
			return
		_batch.inputs.append(">forfeit " + side)
		_batch.reason = reason
		backend.forfeit(side)
		if _ended:
			return
		var lines: Array[TBattleEvent] = [
			TBattleEvent.parse("|message|%s forfeited." % setup.name_of(side)),
			TBattleEvent.parse("|win|" + setup.name_of(setup.other_side(side))),
		]
		_on_update(lines)
		_on_ended(setup.name_of(setup.other_side(side)))

	func _drive_ai() -> void:
		var guard: int = 0
		while (not _pending_ai.is_empty() or not _flush_sides.is_empty()) and not _ended and guard < 64:
			guard += 1
			if not _flush_sides.is_empty():
				var flushed: TBattlePartners = partners.get(_flush_sides[0])
				_flush_sides.remove_at(0)
				if flushed != null:
					_flush(flushed)
				continue
			var side: String = _pending_ai[0]
			_pending_ai.remove_at(0)
			var group: TBattlePartners = partners.get(TBattleSetup.side_of(side))
			if group != null:
				_answer_partner(group, side)
				continue
			var request: TBattleRequest = _requests.get(side)
			if request == null or request.is_wait():
				continue
			var human: bool = not ais.has(side)
			var choice: String = (ais.get(side, stand_in) as TBattleAI).choose(request)
			_once.erase(side)
			if choice.is_empty():
				continue
			var played: bool = _play(side, choice)
			if not played and not String(_rejected_now.get(side, "")).begins_with("[Unavailable choice]"):
				played = _play(side, "default")
			if played and human:
				_batch.accepted.append(side)

	func _on_update(events: Array[TBattleEvent]) -> void:
		_batch.events.append_array(events)

	func _on_request(side: String, request: TBattleRequest) -> void:
		_rqids[side] = request.rqid
		_requests[side] = request
		var group: TBattlePartners = partners.get(side)
		if group != null:
			group.update(request)
			for seat: String in group.seats:
				var reduced: TBattleRequest = group.reduced[seat]
				if ais.has(seat):
					if not reduced.is_wait():
						_pending_ai.append(seat)
				else:
					_batch.requests.append(reduced)
					_batch.request_seats.append(seat)
			if not request.is_wait() and group.ready():
				_flush_sides.append(side)
			return
		if ais.has(side):
			if not request.is_wait():
				_pending_ai.append(side)
			return
		_batch.requests.append(request)
		_batch.request_seats.append(side)

	func _on_rejected(side: String, message: String) -> void:
		_rejected_now[side] = message
		if not ais.has(side) and not partners.has(side):
			_batch.rejected_sides.append(side)
			_batch.rejected_messages.append(message)

	func _on_ended(battle_winner: String) -> void:
		if _ended:
			return
		_ended = true
		_batch.ended = true
		_batch.winner = battle_winner


func _init(p_setup: TBattleSetup, backend: TBattleBackend = null) -> void:
	setup = p_setup.copy()
	setup.merge_partner_teams()
	if setup.battle_seed.is_empty():
		setup.battle_seed = TBattleSetup.random_seed()
	record = TBattleRecord.new()
	record.setup = setup
	_core = Core.new()
	_core.setup = setup
	_core.backend = backend
	if _core.backend == null:
		_core.backend = backend_factory.call() as TBattleBackend if backend_factory.is_valid() else TShowdownEngine.new()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _thread != null:
		_core.stop()
		_thread.wait_to_finish()
		_thread = null


## Uses `ai` for the AI seat `seat` instead of the default random one. Call before `start`.
func set_ai(seat: String, ai: TBattleAI) -> void:
	_ais[seat] = ai


func start() -> Error:
	if state != State.IDLE:
		return ERR_ALREADY_IN_USE
	if _core.backend == null or not setup.is_valid():
		return ERR_INVALID_PARAMETER
	for seat: String in setup.seat_ids():
		if setup.seat_of(seat) == TBattleSetup.Seat.AI:
			_core.ais[seat] = _ais.get(seat, TBattleRandomAI.new(setup.battle_seed + seat))
	for side: String in TBattleSetup.SIDES:
		if setup.has_partners(side):
			_core.partners[side] = TBattlePartners.new(side, setup.partner_seats(side), setup.partner_owners(side))
	_core.stand_in = TBattleRandomAI.new(setup.battle_seed + "stand-in")
	state = State.RUNNING
	_thread = Thread.new()
	var err: Error = _thread.start(_core.run)
	if err != OK:
		state = State.ENDED
		_thread = null
		return err
	var command: Command = Command.new()
	command.kind = Command.Kind.START
	_core.post(command)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.process_frame.connect(poll)
		tree.root.tree_exiting.connect(_on_game_closing)
		var quitter: TGameQuit = TGameQuit.instance()
		if quitter != null:
			quitter.closing.connect(_on_game_closing)
		_hooked_tree = tree
	return OK


## The client of a local seat (a side, or a partner seat such as "p1a"). The session keeps it
## weakly: whoever shows the battle holds it.
func client(seat: String) -> TBattleLocalClient:
	if not setup.has_seat(seat) or setup.seat_of(seat) != TBattleSetup.Seat.LOCAL or _ai_seats.has(seat):
		return null
	var ref: WeakRef = _clients.get(seat)
	var existing: TBattleLocalClient = ref.get_ref() as TBattleLocalClient if ref != null else null
	if existing != null:
		return existing
	var made: TBattleLocalClient = TBattleLocalClient.new(self, seat)
	_clients[seat] = weakref(made)
	if _requests.has(seat):
		made.last_request = _requests[seat]
	return made


## Queues `choice` for `seat`. With `rqid` >= 0 the choice is refused as stale unless it answers the
## seat's latest request. A partner's choice names its own slots ("move 1 2"), or every slot with
## "pass" for its partner's ("pass, move 1 2").
func choose(seat: String, choice: String, rqid: int = -1) -> void:
	if state != State.RUNNING or not _known(seat):
		_reject(seat, REJECT_NOT_RUNNING)
		return
	if not is_valid_choice(choice):
		_reject(seat, REJECT_MALFORMED)
		return
	var command: Command = Command.new()
	command.kind = Command.Kind.CHOOSE
	command.side = seat
	command.text = choice
	command.rqid = rqid
	_core.post(command)


func undo(seat: String) -> void:
	if state != State.RUNNING or not _known(seat):
		return
	var command: Command = Command.new()
	command.kind = Command.Kind.UNDO
	command.side = seat
	_core.post(command)


## Gives up for the seat's whole side (a partner forfeits for both partners).
func forfeit(seat: String, reason: String = REASON_FORFEIT) -> void:
	if state != State.RUNNING or not _known(seat):
		return
	var command: Command = Command.new()
	command.kind = Command.Kind.FORFEIT
	command.side = TBattleSetup.side_of(seat)
	command.text = reason
	_core.post(command)


## The computer plays `seat` from now on (`ai`, or a `TBattleRandomAI`): used when a partner leaves.
## The seat gets no more events or requests and its client, if any, is no longer fed.
func hand_to_ai(seat: String, ai: TBattleAI = null) -> void:
	if state != State.RUNNING or not setup.has_seat(seat) or _ai_seats.has(seat):
		return
	_set_waiting(seat, false)
	_ai_seats[seat] = true
	var command: Command = Command.new()
	command.kind = Command.Kind.TAKE_OVER
	command.side = seat
	command.ai = ai if ai != null else TBattleRandomAI.new(setup.battle_seed + seat + "-takeover")
	_core.post(command)


## The computer answers the seat's pending request once (used when a partner runs out of time).
func choose_for(seat: String) -> void:
	if state != State.RUNNING or not setup.has_seat(seat):
		return
	var command: Command = Command.new()
	command.kind = Command.Kind.CHOOSE_FOR
	command.side = seat
	_core.post(command)


func is_ai_seat(seat: String) -> bool:
	return setup.seat_of(seat) == TBattleSetup.Seat.AI or _ai_seats.has(seat)


func _known(seat: String) -> bool:
	return setup.has_seat(seat) or TBattleSetup.SIDES.has(seat)


## Ends the battle now, even mid-turn, without waiting: seats get `ended("")` at once and the
## worker stops after the backend call it is in.
func cancel() -> void:
	if state == State.RUNNING:
		_finish("", REASON_CANCELLED)
	if _thread != null:
		_core.stop()


## Delivers what the worker produced. Runs by itself every frame while the battle runs.
func poll() -> void:
	if _core == null:
		return
	for batch: Batch in _core.take():
		if batch.finished:
			_join()
		elif state == State.RUNNING:
			_deliver(batch)


## Blocks until the worker has stopped (after `cancel` or the end), then delivers the rest.
func close() -> void:
	if state == State.RUNNING:
		cancel()
	_shutdown(true)


func is_running() -> bool:
	return state == State.RUNNING


func is_waiting_for(side: String) -> bool:
	return _waiting.get(side, false)


func last_request(side: String) -> TBattleRequest:
	return _requests.get(side)


func has_thread() -> bool:
	return _thread != null


static func is_valid_choice(choice: String) -> bool:
	if choice.is_empty() or choice.length() > MAX_CHOICE_LENGTH:
		return false
	for i: int in choice.length():
		if choice.unicode_at(i) < 0x20 or choice.unicode_at(i) == 0x7f:
			return false
	return true


static func filter_events(events: Array[TBattleEvent], side: String) -> Array[TBattleEvent]:
	var result: Array[TBattleEvent] = []
	for event: TBattleEvent in events:
		result.append(event.seen_by(side))
	return result


func _deliver(batch: Batch) -> void:
	record.inputs.append_array(batch.inputs)
	turn = batch.turn
	if not batch.events.is_empty():
		var seen_by: Dictionary[String, Array] = {}
		for seat: String in setup.seat_ids():
			if is_ai_seat(seat):
				continue
			var side: String = TBattleSetup.side_of(seat)
			if not seen_by.has(side):
				seen_by[side] = filter_events(batch.events, side)
			var seen: Array[TBattleEvent] = []
			seen.assign(seen_by[side])
			side_events.emit(seat, seen)
			var local: TBattleLocalClient = _client_of(seat)
			if local != null:
				local.events_received.emit(seen)
		public_events.emit(filter_events(batch.events, ""))
	for i: int in batch.rejected_sides.size():
		var side: String = batch.rejected_sides[i]
		var request: TBattleRequest = _requests.get(side)
		_set_waiting(side, request != null and not request.is_wait())
		_reject(side, batch.rejected_messages[i])
	for side: String in batch.accepted:
		_set_waiting(side, false)
	for side: String in batch.undone:
		var request: TBattleRequest = _requests.get(side)
		_set_waiting(side, request != null and not request.is_wait())
	for i: int in batch.requests.size():
		var request: TBattleRequest = batch.requests[i]
		var seat: String = batch.request_seats[i]
		if _ai_seats.has(seat):
			continue
		_requests[seat] = request
		var local: TBattleLocalClient = _client_of(seat)
		if local != null:
			local.last_request = request
		side_request.emit(seat, request)
		if local != null:
			local.request_received.emit(request)
		_set_waiting(seat, not request.is_wait())
	if batch.ended:
		record.raw_log = batch.raw_log
		_finish(batch.winner, batch.reason)


func _reject(side: String, message: String) -> void:
	side_rejected.emit(side, message)
	var local: TBattleLocalClient = _client_of(side)
	if local != null:
		local.choice_rejected.emit(message)


func _set_waiting(side: String, waiting: bool) -> void:
	if is_ai_seat(side) or _waiting.get(side, false) == waiting:
		return
	_waiting[side] = waiting
	waiting_changed.emit(side, waiting)
	if side.length() == 3:
		for other: String in setup.partner_seats(TBattleSetup.side_of(side)):
			var local: TBattleLocalClient = _client_of(other) if other != side else null
			if local != null:
				local.set_partner_waiting(waiting)


func _finish(battle_winner: String, reason: String) -> void:
	state = State.ENDED
	winner = battle_winner
	end_reason = reason
	record.winner = battle_winner
	record.end_reason = reason
	for seat: String in setup.seat_ids():
		_set_waiting(seat, false)
	ended.emit(battle_winner, reason)
	for seat: String in setup.seat_ids():
		var local: TBattleLocalClient = _client_of(seat)
		if local != null:
			local.end_reason = reason
			local.ended.emit(battle_winner)


func _client_of(side: String) -> TBattleLocalClient:
	var ref: WeakRef = _clients.get(side)
	return ref.get_ref() as TBattleLocalClient if ref != null else null


func _join() -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	if _hooked_tree != null:
		if _hooked_tree.process_frame.is_connected(poll):
			_hooked_tree.process_frame.disconnect(poll)
		if _hooked_tree.root != null and _hooked_tree.root.tree_exiting.is_connected(_on_game_closing):
			_hooked_tree.root.tree_exiting.disconnect(_on_game_closing)
		var quitter: TGameQuit = TGameQuit.instance()
		if quitter != null and quitter.closing.is_connected(_on_game_closing):
			quitter.closing.disconnect(_on_game_closing)
		_hooked_tree = null
	_core.backend = null
	_core.ais.clear()


## The game is closing during the battle (`TGameQuit.closing`, or the root leaving the tree when the
## game quits at once): stops the worker and waits for it now, then closes the simulator (its battle
## holds the Dex). The session may be kept alive by a static (the screen's
## battle) that Godot frees only after its threads, too late to wait for this one.
func _on_game_closing() -> void:
	if _thread == null:
		return
	var backend: TBattleBackend = _core.backend
	cancel()
	_shutdown(false)
	if backend != null and backend.has_method("close"):
		backend.call("close")


func _shutdown(deliver: bool) -> void:
	if _thread != null:
		_core.stop()
		_thread.wait_to_finish()
		_thread = null
	if deliver:
		poll()
	_join()
