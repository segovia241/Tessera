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
var _hooked_tree: SceneTree


class Batch:
	extends RefCounted
	var events: Array[TBattleEvent] = []
	var requests: Array[TBattleRequest] = []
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
	enum Kind { START, CHOOSE, UNDO, FORFEIT }
	var kind: Kind = Kind.START
	var side: String = ""
	var text: String = ""
	var rqid: int = -1


class Core:
	extends RefCounted
	var backend: TBattleBackend
	var setup: TBattleSetup
	var ais: Dictionary[String, TBattleAI] = {}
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
				if command.rqid >= 0 and _rqids.get(command.side, -1) != command.rqid:
					_batch.rejected_sides.append(command.side)
					_batch.rejected_messages.append(REJECT_STALE)
					return
				if _play(command.side, command.text):
					_batch.accepted.append(command.side)
			Command.Kind.UNDO:
				backend.undo(command.side)
				_batch.inputs.append(">%s undo" % command.side)
				_batch.undone.append(command.side)
			Command.Kind.FORFEIT:
				_forfeit(command.side, command.text)

	func _play(side: String, choice: String) -> bool:
		if _ended:
			return false
		_rejected_now.erase(side)
		backend.choose(side, choice)
		if _rejected_now.has(side):
			return false
		_batch.inputs.append(">%s %s" % [side, choice])
		return true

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
		while not _pending_ai.is_empty() and not _ended and guard < 64:
			guard += 1
			var side: String = _pending_ai[0]
			_pending_ai.remove_at(0)
			var request: TBattleRequest = _requests.get(side)
			if request == null or request.is_wait():
				continue
			var choice: String = (ais[side] as TBattleAI).choose(request)
			if choice.is_empty() or _play(side, choice):
				continue
			if not String(_rejected_now.get(side, "")).begins_with("[Unavailable choice]"):
				_play(side, "default")

	func _on_update(events: Array[TBattleEvent]) -> void:
		_batch.events.append_array(events)

	func _on_request(side: String, request: TBattleRequest) -> void:
		_rqids[side] = request.rqid
		_requests[side] = request
		if ais.has(side):
			if not request.is_wait():
				_pending_ai.append(side)
			return
		_batch.requests.append(request)

	func _on_rejected(side: String, message: String) -> void:
		_rejected_now[side] = message
		if not ais.has(side):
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


## Uses `ai` for `side` instead of the default random one. Call before `start`.
func set_ai(side: String, ai: TBattleAI) -> void:
	_ais[side] = ai


func start() -> Error:
	if state != State.IDLE:
		return ERR_ALREADY_IN_USE
	if _core.backend == null or not setup.is_valid():
		return ERR_INVALID_PARAMETER
	for side: String in TBattleSetup.SIDES:
		if setup.seat_of(side) == TBattleSetup.Seat.AI:
			_core.ais[side] = _ais.get(side, TBattleRandomAI.new(setup.battle_seed + side))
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
		_hooked_tree = tree
	return OK


## The client of a local seat. The session keeps it weakly: whoever shows the battle holds it.
func client(side: String) -> TBattleLocalClient:
	if setup.seat_of(side) != TBattleSetup.Seat.LOCAL:
		return null
	var ref: WeakRef = _clients.get(side)
	var existing: TBattleLocalClient = ref.get_ref() as TBattleLocalClient if ref != null else null
	if existing != null:
		return existing
	var made: TBattleLocalClient = TBattleLocalClient.new(self, side)
	_clients[side] = weakref(made)
	if _requests.has(side):
		made.last_request = _requests[side]
	return made


## Queues `choice` for `side`. With `rqid` >= 0 the choice is refused as stale unless it answers the
## side's latest request.
func choose(side: String, choice: String, rqid: int = -1) -> void:
	if state != State.RUNNING or not TBattleSetup.SIDES.has(side):
		_reject(side, REJECT_NOT_RUNNING)
		return
	if not is_valid_choice(choice):
		_reject(side, REJECT_MALFORMED)
		return
	var command: Command = Command.new()
	command.kind = Command.Kind.CHOOSE
	command.side = side
	command.text = choice
	command.rqid = rqid
	_core.post(command)


func undo(side: String) -> void:
	if state != State.RUNNING or not TBattleSetup.SIDES.has(side):
		return
	var command: Command = Command.new()
	command.kind = Command.Kind.UNDO
	command.side = side
	_core.post(command)


func forfeit(side: String, reason: String = REASON_FORFEIT) -> void:
	if state != State.RUNNING or not TBattleSetup.SIDES.has(side):
		return
	var command: Command = Command.new()
	command.kind = Command.Kind.FORFEIT
	command.side = side
	command.text = reason
	_core.post(command)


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
		for side: String in TBattleSetup.SIDES:
			if setup.seat_of(side) == TBattleSetup.Seat.AI:
				continue
			var seen: Array[TBattleEvent] = filter_events(batch.events, side)
			side_events.emit(side, seen)
			var local: TBattleLocalClient = _client_of(side)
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
	for request: TBattleRequest in batch.requests:
		_requests[request.side] = request
		var local: TBattleLocalClient = _client_of(request.side)
		if local != null:
			local.last_request = request
		side_request.emit(request.side, request)
		if local != null:
			local.request_received.emit(request)
		_set_waiting(request.side, not request.is_wait())
	if batch.ended:
		record.raw_log = batch.raw_log
		_finish(batch.winner, batch.reason)


func _reject(side: String, message: String) -> void:
	side_rejected.emit(side, message)
	var local: TBattleLocalClient = _client_of(side)
	if local != null:
		local.choice_rejected.emit(message)


func _set_waiting(side: String, waiting: bool) -> void:
	if setup.seat_of(side) == TBattleSetup.Seat.AI or _waiting.get(side, false) == waiting:
		return
	_waiting[side] = waiting
	waiting_changed.emit(side, waiting)


func _finish(battle_winner: String, reason: String) -> void:
	state = State.ENDED
	winner = battle_winner
	end_reason = reason
	record.winner = battle_winner
	record.end_reason = reason
	for side: String in TBattleSetup.SIDES:
		_set_waiting(side, false)
	ended.emit(battle_winner, reason)
	for side: String in TBattleSetup.SIDES:
		var local: TBattleLocalClient = _client_of(side)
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
		_hooked_tree = null
	_core.backend = null
	_core.ais.clear()


func _shutdown(deliver: bool) -> void:
	if _thread != null:
		_core.stop()
		_thread.wait_to_finish()
		_thread = null
	if deliver:
		poll()
	_join()
