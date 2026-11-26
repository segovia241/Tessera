class_name TScriptContext
extends RefCounted
## One running .pks script: pokeemerald's ScriptContext. Each tick it runs instructions until one
## has to wait (a message, a movement, a delay) or the script ends. Every instruction is a command
## of `TScript`'s registry. While it runs the local player cannot move; when it ends, whatever the
## script did not release is released, so a script never leaves the game stuck.

const STOP: StringName = &"__script_stop"
const MAX_OPS_PER_TICK: int = 4000
const MAX_STACK: int = 20
const LESS: int = 0
const EQUAL: int = 1
const GREATER: int = 2


class MovementRun:
	extends RefCounted
	var node: TesseraActor = null
	var steps: PackedStringArray = PackedStringArray()
	var index: int = 0
	var wait: int = 0
	var facing_locked: bool = false


var runner: TesseraMapScripts = null
var map: TesseraMap = null
var program: TPksProgram = null
var pc: int = 0
var stack: PackedInt32Array = PackedInt32Array()
## The character talked to (`lock`, `faceplayer`, `msgbox` NPC). Null in map scripts and triggers.
var target: TesseraActor = null
## The talk session this script answers, when it started from talking to `target`.
var talk: TTalkSession = null
## Result of the last compare: LESS, EQUAL or GREATER.
var comparison: int = EQUAL
## Run everything at once, without waiting: the map scripts that run when the map loads.
var immediate: bool = false
var released: bool = false
var done: bool = false
var frame: int = 0
var error: String = ""
## Free storage for commands, kept between instructions.
var data: Dictionary = {}
var movements: Dictionary[TesseraActor, MovementRun] = {}

var _wait: Callable = Callable()
var _finished: bool = false
var _player: TesseraPlayer = null
var _paused: Array[TController] = []
var _locked_player: bool = false


func _init(p_runner: TesseraMapScripts, p_program: TPksProgram, label: String = "", p_target: TesseraActor = null,
		p_talk: TTalkSession = null) -> void:
	runner = p_runner
	map = p_runner.map if p_runner != null else null
	program = p_program
	target = p_target
	talk = p_talk
	if not label.is_empty():
		pc = program.labels.get(label, program.ops.size())


## Runs the whole script now, skipping every wait (map scripts on load).
func run_immediate() -> void:
	immediate = true
	var guard: int = 0
	while not done and guard < 100:
		tick()
		guard += 1
	if not done:
		finish()


func tree() -> SceneTree:
	return map.get_tree() if map != null and map.is_inside_tree() else null


## The player this script belongs to: the one who talked, else the map's local player.
func player() -> TesseraPlayer:
	if _player != null and is_instance_valid(_player):
		return _player
	_player = null
	if map == null:
		return null
	if talk != null:
		_player = map.node_for_actor(talk.talker) as TesseraPlayer
	if _player == null and runner != null:
		_player = runner.local_player()
	return _player


func lock_player() -> void:
	var node: TesseraPlayer = player()
	if node != null and node.player_controller != null and not _locked_player:
		node.player_controller.lock(self)
		_locked_player = true


func unlock_player() -> void:
	if not _locked_player:
		return
	_locked_player = false
	if _player != null and is_instance_valid(_player) and _player.player_controller != null:
		_player.player_controller.unlock(self)


func tick() -> void:
	if done:
		return
	frame += 1
	_step_movements()
	if _wait.is_valid():
		if not _wait.call():
			return
		_wait = Callable()
	var count: int = 0
	while not done and count < MAX_OPS_PER_TICK:
		if pc < 0 or pc >= program.ops.size():
			finish()
			return
		var instruction: TPksProgram.Op = program.ops[pc]
		pc += 1
		count += 1
		if instruction.op.begins_with("."):
			finish()
			return
		var handler: Callable = TScript.command(instruction.op)
		if not handler.is_valid():
			fail("unknown command '%s' (TScript.register)" % instruction.op)
			continue
		var result: Variant = handler.call(self, instruction.args)
		if result is StringName and result == STOP:
			if not done:
				finish()
			return
		if result is Callable:
			if immediate:
				continue
			var waiting: Callable = result
			if not waiting.call():
				_wait = waiting
				return


## Ends the script (`end`, or `return` with nothing to return to) and releases what it holds.
func finish() -> void:
	if _finished:
		return
	_finished = true
	done = true
	movements.clear()
	if immediate or map == null:
		return
	if not released:
		release_all()


## What `release` does: paused characters move again, the talk ends, a held message closes.
func release_all() -> void:
	released = true
	for controller: TController in _paused:
		controller.paused = false
	_paused.clear()
	if talk != null and map != null and is_instance_valid(map):
		map.end_talk(talk)
	if immediate:
		return
	var box: TMessageScreen = TMessage.box()
	if box != null and box.hold:
		box.close()


## Frees the player once the script is over. The runner calls it a tick after the script ended,
## so the press that closed the last message does not start it again.
func dispose() -> void:
	if not _finished:
		finish()
	unlock_player()


## Stops a character's own movement until `release`.
func hold(actor: TActor) -> void:
	if actor == null or actor.controller == null or actor.is_player or actor.controller.paused:
		return
	actor.controller.paused = true
	_paused.append(actor.controller)


func goto_label(label: String) -> bool:
	if not program.labels.has(label):
		fail("there is no label '%s'" % label)
		return false
	pc = program.labels[label]
	return true


func call_label(label: String) -> void:
	if stack.size() >= MAX_STACK:
		fail("too many nested calls")
		return
	stack.append(pc)
	if not goto_label(label):
		stack.remove_at(stack.size() - 1)


func do_return() -> void:
	if stack.is_empty():
		finish()
	else:
		pc = stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)


func current_line() -> int:
	return program.line_at(pc - 1)


## Reports a script error with its file and line; the script goes on with the next instruction.
func fail(message: String) -> void:
	error = "%s:%d: %s" % [program.path, current_line(), message]
	push_warning("TScript: " + error)


## Makes `node` take the movement steps ("walk_left", "face_down"...) one after the other.
func start_movement(node: TesseraActor, steps: PackedStringArray) -> void:
	if node == null or node.actor == null:
		return
	var run: MovementRun = MovementRun.new()
	run.node = node
	for step: String in steps:
		if TScriptMovement.is_known(step):
			run.steps.append(step)
		else:
			fail("unknown movement '%s'" % step)
	hold(node.actor)
	movements[node] = run


func movement_finished(node: TesseraActor = null) -> bool:
	if node == null:
		return movements.is_empty()
	return not movements.has(node)


func _step_movements() -> void:
	if movements.is_empty():
		return
	for node: TesseraActor in movements.keys():
		var run: MovementRun = movements[node]
		if not is_instance_valid(node) or node.actor == null or node.actor.removed:
			movements.erase(node)
			continue
		if node.actor.is_moving():
			continue
		if run.wait > 0:
			run.wait -= 1
			continue
		if run.index >= run.steps.size():
			movements.erase(node)
			continue
		var step: String = run.steps[run.index]
		run.index += 1
		TScriptMovement.apply(self, run, step)
