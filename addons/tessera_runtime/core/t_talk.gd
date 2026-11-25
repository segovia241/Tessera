class_name TTalk
extends RefCounted
## The talk sessions of one TWorld (TWorld.get_talks), after BW2's talk events. begin(talker, target)
## locks the talker's TPlayerController and pauses the controllers of every non-player actor
## (`pause_all`, BW2's ActorsPauseAll) or only the target's; the target finishes the step it is
## taking, turns to face the talker unless its TTalkTarget says otherwise (BW2's ActorSetEyeToEye),
## and `started` fires. end(session) undoes it all and fires `ended`. While `remote` is set (a
## network client), nothing is paused or turned here: `remote.call(session, begin)` asks the
## authority, which answers with confirm or refuse.

signal started(session: TTalkSession)
signal ended(session: TTalkSession)

var pause_all: bool = true
var remote: Callable = Callable()

var _world_ref: WeakRef
var _sessions: Array[TTalkSession] = []
var _holds: Dictionary[TActor, int] = {}
var _owned: Dictionary[TActor, bool] = {}


func _init(p_world: TWorld) -> void:
	_world_ref = weakref(p_world)
	p_world.step_finished.connect(_on_step_finished)
	p_world.actor_removed.connect(_on_actor_removed)


func world() -> TWorld:
	return _world_ref.get_ref() as TWorld


func sessions() -> Array[TTalkSession]:
	return _sessions


func session_for(talker: TActor) -> TTalkSession:
	for s: TTalkSession in _sessions:
		if s.talker == talker:
			return s
	return null


func is_talking(actor: TActor) -> bool:
	for s: TTalkSession in _sessions:
		if s.talker == actor or s.target == actor:
			return true
	return false


func is_held(actor: TActor) -> bool:
	return _holds.has(actor)


func begin(talker: TActor, target: TActor, peer: int = 0) -> TTalkSession:
	var w: TWorld = world()
	if w == null or talker == null or target == null or talker == target or target.is_player:
		return null
	if talker.removed or target.removed or w.get_actor(talker.id) != talker or w.get_actor(target.id) != target:
		return null
	var existing: TTalkSession = session_for(talker)
	if existing != null:
		if existing.target == target:
			return existing
		end(existing)
	var s: TTalkSession = TTalkSession.new(talker, target, w.interaction_cell(talker), peer)
	_sessions.append(s)
	var pc: TPlayerController = talker.controller as TPlayerController
	if pc != null:
		pc.lock(s)
	if peer == 0 and remote.is_valid():
		s.remote = true
		remote.call(s, true)
		return s
	_hold_for(s)
	_check_ready(s)
	return s


func end(session: TTalkSession) -> void:
	if session == null or session.state == TTalkSession.ENDED or not _sessions.has(session):
		return
	_sessions.erase(session)
	session.state = TTalkSession.ENDED
	_release(session)
	var pc: TPlayerController = session.talker.controller as TPlayerController
	if pc != null:
		pc.unlock(session)
	if session.remote and not session.refused and remote.is_valid():
		remote.call(session, false)
	ended.emit(session)


func end_all() -> void:
	while not _sessions.is_empty():
		end(_sessions[_sessions.size() - 1])


func confirm(session: TTalkSession) -> void:
	if session == null or session.state != TTalkSession.WAITING or not _sessions.has(session):
		return
	session.state = TTalkSession.ACTIVE
	started.emit(session)


func refuse(session: TTalkSession) -> void:
	if session == null or session.state == TTalkSession.ENDED:
		return
	session.refused = true
	end(session)


func face_talker(session: TTalkSession) -> void:
	var w: TWorld = world()
	if w == null or session == null or session.remote or session.state == TTalkSession.ENDED:
		return
	w.face(session.target, TDir.opposite(session.talker.facing))


func set_remote(handler: Callable) -> void:
	if handler == remote:
		return
	remote = handler
	var i: int = 0
	while i < _sessions.size():
		var s: TTalkSession = _sessions[i]
		i += 1
		if s.peer != 0:
			continue
		if handler.is_valid():
			if not s.remote:
				_release(s)
				s.remote = true
				handler.call(s, true)
		elif s.remote:
			s.remote = false
			_hold_for(s)
			_check_ready(s)


func _hold_for(session: TTalkSession) -> void:
	var w: TWorld = world()
	if w == null:
		return
	if pause_all:
		for a: TActor in w.get_actors():
			if not a.is_player and not a.removed:
				_hold(session, a)
	else:
		_hold(session, session.target)


func _hold(session: TTalkSession, actor: TActor) -> void:
	session.held.append(actor)
	var n: int = _holds.get(actor, 0)
	_holds[actor] = n + 1
	if n == 0 and actor.controller != null and not actor.controller.paused:
		actor.controller.paused = true
		_owned[actor] = true


func _release(session: TTalkSession) -> void:
	for actor: TActor in session.held:
		var n: int = _holds.get(actor, 0) - 1
		if n > 0:
			_holds[actor] = n
			continue
		_holds.erase(actor)
		if _owned.has(actor):
			_owned.erase(actor)
			if actor.controller != null:
				actor.controller.paused = false
	session.held.clear()


func _check_ready(session: TTalkSession) -> void:
	if session.state != TTalkSession.WAITING or session.remote or session.target.is_moving():
		return
	session.state = TTalkSession.ACTIVE
	if TTalkTarget.turns(session.target):
		face_talker(session)
	started.emit(session)


func _on_step_finished(actor: TActor) -> void:
	var i: int = _sessions.size() - 1
	while i >= 0:
		if i < _sessions.size() and _sessions[i].target == actor:
			_check_ready(_sessions[i])
		i -= 1


func _on_actor_removed(actor: TActor) -> void:
	if not _sessions.is_empty():
		var gone: Array[TTalkSession] = []
		for s: TTalkSession in _sessions:
			if s.talker == actor or s.target == actor:
				gone.append(s)
		for s: TTalkSession in gone:
			end(s)
		for s: TTalkSession in _sessions:
			s.held.erase(actor)
	_holds.erase(actor)
	_owned.erase(actor)
