class_name TScriptCommands
extends RefCounted
## The script commands the runtime carries out by itself, with pokeemerald's names and arguments
## (asm/macros/event.inc, src/scrcmd.c): flow, flags and variables, messages and choices,
## characters and their movement, sounds and music, screen fades and warps. Each one is a handler
## of `TScript`'s registry. Commands that need a system the runtime does not have are in
## `TScriptStubs`.

const MSGBOX_NPC: int = 2
const MSGBOX_SIGN: int = 3
const MSGBOX_DEFAULT: int = 4
const MSGBOX_YESNO: int = 5
const CAMERA_ID: int = 127
const MULTI_B_PRESSED: int = 127
const SIGN_STYLE: StringName = &"sign"
const CONDITIONS: Dictionary[String, int] = {"lt": 0, "eq": 1, "gt": 2, "le": 3, "ge": 4, "ne": 5}
## pokeemerald's FadeScreen(mode, 0): 16 levels, 2 a frame.
const FADE_SECONDS: float = 8.0 / 60.0
const CONSTANTS: Dictionary[String, int] = {
	"SPEED_NORMAL": 0, "SPEED_SLOW": 1, "SPEED_FAST": 2, "SPEED_FASTER": 3,
	"AXIS_X_FIRST": 0, "AXIS_Y_FIRST": 1,
}


static func register_all() -> void:
	for constant_name: String in CONSTANTS:
		TScript.register_constant(constant_name, CONSTANTS[constant_name])
	var table: Dictionary[String, Callable] = {
		"end": _end, "return": _return, "goto": _goto, "call": _call,
		"nop": _nop, "nop1": _nop, "waitstate": _nop,
		"goto_if_set": _flag_jump.bind(true, false), "goto_if_unset": _flag_jump.bind(false, false),
		"call_if_set": _flag_jump.bind(true, true), "call_if_unset": _flag_jump.bind(false, true),
		"compare": _compare_values, "compare_var_to_var": _compare_values, "compare_var_to_value": _compare_to_value,
		"goto_if": _condition_jump.bind(false), "call_if": _condition_jump.bind(true),
		"switch": _switch, "case": _case, "delay": _delay,
		"setflag": _setflag, "clearflag": _clearflag, "checkflag": _checkflag,
		"setvar": _setvar, "addvar": _addvar, "subvar": _subvar, "copyvar": _copyvar, "setorcopyvar": _setorcopyvar,
		"random": _random,
		"checktrainerflag": _checktrainerflag, "settrainerflag": _trainerflag.bind(true), "cleartrainerflag": _trainerflag.bind(false),
		"msgbox": _msgbox, "msgstyle": _msgstyle, "message": _message, "waitmessage": _waitmessage,
		"closemessage": _closemessage, "waitbuttonpress": _waitbuttonpress, "yesnobox": _yesnobox,
		"multichoice": _multichoice.bind(false), "multichoicedefault": _multichoice.bind(true),
		"bufferstring": _bufferstring, "buffernumberstring": _buffernumberstring,
		"setstringvar": _setstringvar, "bufferstringvar": _bufferstringvar,
		"lock": _lock_command.bind(false), "lockall": _lock_command.bind(true),
		"release": _release, "releaseall": _release, "faceplayer": _faceplayer,
		"applymovement": _applymovement, "waitmovement": _waitmovement, "turnobject": _turnobject,
		"removeobject": _removeobject, "addobject": _addobject,
		"showobjectat": _set_shown_at.bind(true), "hideobjectat": _set_shown_at.bind(false),
		"showobject": _set_shown.bind(true), "hideobject": _set_shown.bind(false),
		"setobjectxy": _setobjectxy, "walkto": _walkto, "approachplayer": _approachplayer,
		"faceobject": _faceobject.bind(false), "faceeachother": _faceobject.bind(true),
		"playse": _playse, "waitse": _waitse, "playbgm": _playbgm, "savebgm": _savebgm,
		"fadenewbgm": _fadenewbgm, "fadedefaultbgm": _fadedefaultbgm, "fadeoutbgm": _fadeoutbgm, "fadeinbgm": _fadeinbgm,
		"playfanfare": _playfanfare, "waitfanfare": _waitfanfare,
		"fadescreen": _fadescreen.bind(false), "fadescreenspeed": _fadescreen.bind(true),
		"warp": _warp.bind(false), "warpsilent": _warp.bind(true), "warpteleport": _warp.bind(false),
		"special": _special.bind(false), "specialvar": _special.bind(true),
	}
	for condition: String in CONDITIONS:
		table["goto_if_" + condition] = _compare_jump.bind(condition, false)
		table["call_if_" + condition] = _compare_jump.bind(condition, true)
	for command: String in table:
		TScript.register(command, table[command])
	TScript.register_special("GetPlayerFacingDirection", _special_player_facing)


static func arg(a: PackedStringArray, index: int, default_value: String = "") -> String:
	return a[index] if index < a.size() else default_value


static func compare(a: int, b: int) -> int:
	return TScriptContext.LESS if a < b else (TScriptContext.EQUAL if a == b else TScriptContext.GREATER)


static func test(comparison: int, condition: int) -> bool:
	match condition:
		0:
			return comparison == TScriptContext.LESS
		1:
			return comparison == TScriptContext.EQUAL
		2:
			return comparison == TScriptContext.GREATER
		3:
			return comparison != TScriptContext.GREATER
		4:
			return comparison != TScriptContext.LESS
		5:
			return comparison != TScriptContext.EQUAL
	return false


## The text of an argument: the text behind a label of the program, or the argument itself.
static func text_of(ctx: TScriptContext, argument: String) -> String:
	if ctx.program.has_label(argument):
		return ctx.program.text(argument)
	return TPksProgram.unquote(argument)


## The character an argument names: a local id, OBJ_EVENT_ID_PLAYER, a variable holding one of
## them, or a node name. Reports an error and gives null when there is none.
static func object_of(ctx: TScriptContext, id: String) -> TesseraActor:
	if ctx.runner == null:
		return null
	var key: Variant = id
	if TScript.has_constant(id):
		key = TScript.constant(id)
	elif id.is_valid_int() or id.begins_with("0x"):
		key = TScript.raw_value(id)
	elif TScript.is_var_name(id):
		key = TScript.get_var(id)
	var node: TesseraActor = ctx.runner.find_object(key, ctx)
	if node == null:
		ctx.fail("there is no object '%s' on the map (node name, local id or OBJ_EVENT_ID_PLAYER)" % id)
	return node


## Opens the message box with `text` for a script. Null when the script runs without waits.
static func show_message(ctx: TScriptContext, text: String, hold: bool, type: int = MSGBOX_DEFAULT) -> TMessageScreen:
	var tree: SceneTree = ctx.tree()
	if ctx.immediate or tree == null:
		return null
	ctx.lock_player()
	var options: Dictionary = {"hold": hold}
	var style_name: String = str(ctx.data.get("message_style", ""))
	if style_name.is_empty() and type == MSGBOX_SIGN:
		style_name = SIGN_STYLE
	if not style_name.is_empty() and TMessage.named_style(StringName(style_name)) != null:
		options["style"] = TMessage.named_style(StringName(style_name))
	return TMessage.open(tree, text, options)


static func wait_closed() -> Callable:
	return func() -> bool: return not TMessage.is_open()


static func wait_printed() -> Callable:
	return func() -> bool:
		var box: TMessageScreen = TMessage.box()
		return box == null or box.is_printed()


static func wait_press_after_print() -> Callable:
	return func() -> bool:
		var box: TMessageScreen = TMessage.box()
		return box == null or (box.is_printed() and box.presses > 0)


static func then(first: Callable, second: Callable) -> Callable:
	var passed: Array[bool] = [false]
	return func() -> bool:
		if not passed[0]:
			if not first.call():
				return false
			passed[0] = true
		return second.call()


## Shows a list of choices on the message box and waits; VAR_RESULT gets the index picked (1 for
## Yes and 0 for No with `yes_no`), or `cancel_value` on cancel when `can_cancel`.
static func choose(ctx: TScriptContext, options: PackedStringArray, cursor: int, can_cancel: bool, cancel_value: int,
		yes_no: bool) -> Callable:
	var state: Array[int] = [0, cancel_value]
	return func() -> bool:
		var box: TMessageScreen = TMessage.box()
		if state[0] == 0:
			if box == null and ctx.tree() != null:
				box = TMessage.open(ctx.tree(), "", {"hold": true})
			if box == null:
				state[0] = 2
			elif not box.is_printed():
				return false
			else:
				var on_chosen: Callable = func(picked: int) -> void:
					state[1] = picked
					state[0] = 2
				box.chosen.connect(on_chosen, CONNECT_ONE_SHOT)
				box.ask(options, cursor, cancel_value if can_cancel else -1)
				state[0] = 1
				return false
		if state[0] == 1:
			if box != null:
				return false
			state[0] = 2
		var result: int = state[1]
		if yes_no:
			result = 1 if result == 0 else 0
		TScript.set_var(TScript.RESULT, result)
		TMessage.close()
		return true


static func lock(ctx: TScriptContext, all: bool) -> Variant:
	if ctx.map == null or ctx.immediate:
		return null
	ctx.lock_player()
	ctx.released = false
	var kept: TActor = ctx.target.actor if not all and ctx.target != null and is_instance_valid(ctx.target) else null
	for actor: TActor in ctx.map.world.get_actors():
		if actor != kept:
			ctx.hold(actor)
	return func() -> bool:
		var player: TesseraPlayer = ctx.player()
		if player != null and player.actor != null and player.actor.is_moving():
			return false
		if kept != null and not kept.removed:
			if kept.is_moving():
				return false
			ctx.hold(kept)
		return true


static func face_player(ctx: TScriptContext) -> void:
	var player: TesseraPlayer = ctx.player()
	var node: TesseraActor = ctx.target
	if ctx.map == null or node == null or not is_instance_valid(node) or node.actor == null or player == null or node == player:
		return
	var facing: int = TDir.opposite(player.actor.facing) if ctx.talk != null else TScriptMovement.facing_toward(node.actor.cell, player.actor.cell)
	ctx.map.world.face(node.actor, facing)


static func _end(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	ctx.finish()
	return TScriptContext.STOP


static func _return(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	ctx.do_return()
	if ctx.done:
		return TScriptContext.STOP
	return null


static func _goto(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	ctx.goto_label(arg(a, 0))
	return null


static func _call(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	ctx.call_label(arg(a, 0))
	return null


static func _nop(_ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	return null


static func _jump(ctx: TScriptContext, label: String, is_call: bool) -> void:
	if is_call:
		ctx.call_label(label)
	else:
		ctx.goto_label(label)


static func _flag_jump(ctx: TScriptContext, a: PackedStringArray, wanted: bool, is_call: bool) -> Variant:
	if TScript.get_flag(arg(a, 0)) == wanted:
		_jump(ctx, arg(a, 1), is_call)
	return null


static func _compare_values(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	ctx.comparison = compare(TScript.value(arg(a, 0)), TScript.value(arg(a, 1)))
	return null


static func _compare_to_value(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	ctx.comparison = compare(TScript.value(arg(a, 0)), TScript.raw_value(arg(a, 1)))
	return null


static func _compare_jump(ctx: TScriptContext, a: PackedStringArray, condition: String, is_call: bool) -> Variant:
	var label: String = arg(a, 0)
	if a.size() >= 3:
		ctx.comparison = compare(TScript.value(arg(a, 0)), TScript.value(arg(a, 1)))
		label = arg(a, 2)
	if test(ctx.comparison, CONDITIONS[condition]):
		_jump(ctx, label, is_call)
	return null


static func _condition_jump(ctx: TScriptContext, a: PackedStringArray, is_call: bool) -> Variant:
	if test(ctx.comparison, TScript.value(arg(a, 0))):
		_jump(ctx, arg(a, 1), is_call)
	return null


static func _switch(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_var("VAR_0x8000", TScript.value(arg(a, 0)))
	return null


static func _case(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	ctx.comparison = compare(TScript.get_var("VAR_0x8000"), TScript.value(arg(a, 0)))
	if ctx.comparison == TScriptContext.EQUAL:
		ctx.goto_label(arg(a, 1))
	return null


static func _delay(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var until: int = ctx.frame + TScript.value(arg(a, 0))
	return func() -> bool: return ctx.frame >= until


static func _setflag(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_flag(arg(a, 0), true)
	return null


static func _clearflag(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_flag(arg(a, 0), false)
	return null


static func _checkflag(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	ctx.comparison = TScriptContext.EQUAL if TScript.get_flag(arg(a, 0)) else TScriptContext.LESS
	return null


static func _setvar(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_var(arg(a, 0), TScript.raw_value(arg(a, 1)))
	return null


static func _addvar(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_var(arg(a, 0), TScript.get_var(arg(a, 0)) + TScript.raw_value(arg(a, 1)))
	return null


static func _subvar(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_var(arg(a, 0), TScript.get_var(arg(a, 0)) - TScript.value(arg(a, 1)))
	return null


static func _copyvar(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_var(arg(a, 0), TScript.get_var(arg(a, 1)))
	return null


static func _setorcopyvar(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_var(arg(a, 0), TScript.value(arg(a, 1)))
	return null


static func _random(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_var(TScript.RESULT, TScript.rng.randi() % maxi(1, TScript.value(arg(a, 0))))
	return null


static func _checktrainerflag(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	ctx.comparison = TScriptContext.EQUAL if TScript.trainer_defeated(arg(a, 0)) else TScriptContext.LESS
	return null


static func _trainerflag(_ctx: TScriptContext, a: PackedStringArray, on: bool) -> Variant:
	TScript.set_trainer_defeated(arg(a, 0), on)
	return null


static func _msgbox(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var text: String = text_of(ctx, arg(a, 0))
	var type: int = TScript.value(arg(a, 1)) if a.size() > 1 else MSGBOX_DEFAULT
	if ctx.immediate:
		return null
	match type:
		MSGBOX_NPC:
			var locked: Variant = lock(ctx, false)
			var shown: Array[bool] = [false]
			return func() -> bool:
				if not shown[0]:
					if locked is Callable and not (locked as Callable).call():
						return false
					shown[0] = true
					face_player(ctx)
					show_message(ctx, text, false)
					return false
				if TMessage.is_open():
					return false
				ctx.release_all()
				return true
		MSGBOX_SIGN:
			lock(ctx, true)
			show_message(ctx, text, false, MSGBOX_SIGN)
			return func() -> bool:
				if TMessage.is_open():
					return false
				ctx.release_all()
				return true
		MSGBOX_YESNO:
			show_message(ctx, text, true)
			return then(wait_printed(), choose(ctx, PackedStringArray(["MESSAGE_YES", "MESSAGE_NO"]), 0, true, 1, true))
		MSGBOX_DEFAULT:
			show_message(ctx, text, true)
			return wait_press_after_print()
	show_message(ctx, text, false)
	return wait_closed()


static func _msgstyle(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	ctx.data["message_style"] = text_of(ctx, arg(a, 0))
	return null


static func _message(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	show_message(ctx, text_of(ctx, arg(a, 0)), true)
	return null


static func _waitmessage(_ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	return wait_printed()


static func _closemessage(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	if not ctx.immediate:
		TMessage.close()
	return null


static func _waitbuttonpress(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	var box: TMessageScreen = TMessage.box()
	var seen: int = box.presses if box != null else 0
	var start: int = ctx.frame
	return func() -> bool:
		var current: TMessageScreen = TMessage.box()
		if current != null:
			return current.is_printed() and current.presses > seen
		return ctx.frame > start and (TGameInput.is_just_pressed(&"interact") or TGameInput.is_just_pressed(&"cancel"))


static func _yesnobox(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	return choose(ctx, PackedStringArray(["MESSAGE_YES", "MESSAGE_NO"]), 0, true, 1, true)


static func _multichoice(ctx: TScriptContext, a: PackedStringArray, with_default: bool) -> Variant:
	var text: String = TScript.format_text(text_of(ctx, arg(a, 2)))
	var parts: PackedStringArray = text.split("|") if text.contains("|") else TMessageParser.normalize(text).replace("\f", "\n").split("\n")
	var options: PackedStringArray = PackedStringArray()
	for part: String in parts:
		if not part.strip_edges().is_empty():
			options.append(part.strip_edges())
	var cursor: int = TScript.value(arg(a, 3, "0")) if with_default else 0
	var ignore_cancel: int = TScript.value(arg(a, 4 if with_default else 3, "0"))
	return choose(ctx, options, cursor, ignore_cancel == 0, MULTI_B_PRESSED, false)


static func _bufferstring(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_string_var(arg(a, 0), TScript.format_text(text_of(ctx, arg(a, 1))))
	return null


static func _buffernumberstring(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_string_var(arg(a, 0), str(TScript.value(arg(a, 1))))
	return null


static func _setstringvar(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	if arg(a, 0).is_empty():
		ctx.fail("setstringvar needs the name of a text (TEXT_X)")
		return null
	TScript.set_text(arg(a, 0), TScript.format_text(text_of(ctx, arg(a, 1))))
	return null


static func _bufferstringvar(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_string_var(arg(a, 0), TScript.get_text(arg(a, 1)))
	return null


static func _lock_command(ctx: TScriptContext, _a: PackedStringArray, all: bool) -> Variant:
	return lock(ctx, all)


static func _release(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	ctx.release_all()
	return null


static func _faceplayer(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	face_player(ctx)
	return null


static func _is_camera(id: String) -> bool:
	if TScript.has_constant(id):
		return TScript.constant(id) == CAMERA_ID
	return id.is_valid_int() and id.to_int() == CAMERA_ID


static func _applymovement(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	if ctx.immediate:
		return null
	if _is_camera(arg(a, 0)):
		ctx.fail("applymovement: the camera object is not available")
		return null
	var node: TesseraActor = object_of(ctx, arg(a, 0))
	if node != null:
		ctx.start_movement(node, ctx.program.movement(arg(a, 1)))
	return null


static func _waitmovement(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var id: String = arg(a, 0, "0")
	if _is_camera(id):
		return null
	var node: TesseraActor = null if id == "0" else object_of(ctx, id)
	return func() -> bool: return ctx.movement_finished(node)


static func _turnobject(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var node: TesseraActor = object_of(ctx, arg(a, 0))
	if node != null and node.actor != null:
		ctx.map.world.face(node.actor, TScript.value(arg(a, 1)))
	return null


static func _removeobject(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var node: TesseraActor = object_of(ctx, arg(a, 0))
	if node != null and not (node is TesseraPlayer):
		ctx.movements.erase(node)
		ctx.runner.remove_object(node, true)
	return null


static func _same_map(ctx: TScriptContext, argument: String) -> bool:
	if argument.is_empty() or ctx.map == null:
		return true
	var path: String = TScript.map_scene_path(argument)
	return path.is_empty() or path == ctx.map.scene_path()


static func _addobject(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	if ctx.runner != null and _same_map(ctx, arg(a, 1)):
		ctx.runner.add_object(TScript.value(arg(a, 0)))
	return null


static func _set_shown_at(ctx: TScriptContext, a: PackedStringArray, shown: bool) -> Variant:
	if ctx.runner == null or not _same_map(ctx, arg(a, 1)):
		return null
	var node: TesseraActor = ctx.runner.find_object(TScript.value(arg(a, 0)), ctx)
	if node != null:
		node.visible = shown
	return null


static func _set_shown(ctx: TScriptContext, a: PackedStringArray, shown: bool) -> Variant:
	var node: TesseraActor = object_of(ctx, arg(a, 0))
	if node != null:
		node.visible = shown
	return null


static func _setobjectxy(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var node: TesseraActor = object_of(ctx, arg(a, 0))
	if node != null and node.actor != null:
		ctx.map.world.place_actor(node.actor, Vector2i(TScript.value(arg(a, 1)), TScript.value(arg(a, 2))))
		node.sync_view()
	return null


static func _walkto(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var node: TesseraActor = object_of(ctx, arg(a, 0))
	if node != null and node.actor != null and not ctx.immediate:
		var goal: Vector2i = Vector2i(TScript.value(arg(a, 1)), TScript.value(arg(a, 2)))
		ctx.start_movement(node, TScriptMovement.walk_route(node.actor.cell, goal, TScript.value(arg(a, 3, "0")), TScript.value(arg(a, 4, "0"))))
	return null


static func _approachplayer(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var node: TesseraActor = object_of(ctx, arg(a, 0))
	var player: TesseraPlayer = ctx.player()
	if node != null and node.actor != null and player != null and player.actor != null and node != player and not ctx.immediate:
		ctx.start_movement(node, TScriptMovement.approach_route(node.actor.cell, player.actor.cell, TScript.value(arg(a, 1, "0"))))
	return null


static func _faceobject(ctx: TScriptContext, a: PackedStringArray, both: bool) -> Variant:
	var first: TesseraActor = object_of(ctx, arg(a, 0))
	var second: TesseraActor = object_of(ctx, arg(a, 1))
	if first == null or second == null or first == second or first.actor == null or second.actor == null:
		return null
	var facing: int = TScriptMovement.facing_toward(first.actor.cell, second.actor.cell)
	ctx.map.world.face(first.actor, facing)
	if both:
		ctx.map.world.face(second.actor, TDir.opposite(facing))
	return null


static func _playse(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	if ctx.immediate or ctx.runner == null:
		return null
	var stream: AudioStream = TScript.sound_stream(arg(a, 0))
	if stream == null:
		ctx.fail("there is no sound '%s' (TScript.sounds or TScript.sound_dirs)" % arg(a, 0))
	else:
		ctx.runner.play_sound(stream)
	return null


static func _waitse(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	if ctx.immediate or ctx.runner == null:
		return null
	var runner: TesseraMapScripts = ctx.runner
	return func() -> bool: return not runner.sound_playing()


static func _music(ctx: TScriptContext, argument: String) -> AudioStream:
	var stream: AudioStream = TScript.music_stream(argument)
	if stream == null:
		ctx.fail("there is no music '%s' (TScript.music or TScript.music_dirs)" % argument)
	return stream


static func _playbgm(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var stream: AudioStream = _music(ctx, arg(a, 0))
	if stream == null or ctx.runner == null:
		return null
	if TScript.value(arg(a, 1, "0")) != 0:
		ctx.runner.saved_music = stream
	if not ctx.immediate and ctx.tree() != null:
		TMapMusic.play(ctx.tree(), stream)
	return null


static func _savebgm(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	if ctx.runner != null:
		ctx.runner.saved_music = _music(ctx, arg(a, 0))
	return null


static func _fadenewbgm(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var stream: AudioStream = _music(ctx, arg(a, 0))
	if stream != null and not ctx.immediate and ctx.tree() != null:
		TMapMusic.play(ctx.tree(), stream)
	return null


static func _fadedefaultbgm(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	if ctx.runner != null and not ctx.immediate:
		ctx.runner.saved_music = null
		ctx.runner.play_map_music()
	return null


static func _fade_seconds(speed: int) -> float:
	return 1.0 / maxf(1.0, float(speed))


static func wait_tween(tween: Tween) -> Variant:
	if tween == null or not tween.is_valid():
		return null
	return func() -> bool: return not tween.is_valid() or not tween.is_running()


static func _fadeoutbgm(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	if ctx.immediate or ctx.runner == null:
		return null
	return wait_tween(ctx.runner.fade_music(false, _fade_seconds(TScript.value(arg(a, 0, "0")))))


static func _fadeinbgm(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	if not ctx.immediate and ctx.runner != null:
		ctx.runner.fade_music(true, _fade_seconds(TScript.value(arg(a, 0, "0"))))
	return null


static func _playfanfare(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	if ctx.immediate or ctx.runner == null:
		return null
	var stream: AudioStream = TScript.fanfare_stream(arg(a, 0))
	if stream == null:
		ctx.fail("there is no fanfare '%s' (TScript.fanfares or TScript.fanfare_dirs)" % arg(a, 0))
	else:
		ctx.runner.play_fanfare(stream)
	return null


static func _waitfanfare(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	if ctx.immediate or ctx.runner == null:
		return null
	var runner: TesseraMapScripts = ctx.runner
	return func() -> bool: return not runner.fanfare_playing()


## How long `fadescreenspeed` takes, as pokeemerald's BeginNormalPaletteFade: a speed of 0 or more
## waits that many frames between the 8 steps; a negative one takes bigger steps (2 - speed levels).
static func fade_seconds(speed: int) -> float:
	if speed < 0:
		return ceilf(16.0 / float(2 - speed)) / 60.0
	return 8.0 * float(speed + 1) / 60.0


static func _fadescreen(ctx: TScriptContext, a: PackedStringArray, with_speed: bool) -> Variant:
	if ctx.immediate or ctx.runner == null:
		return null
	var mode: int = TScript.value(arg(a, 0))
	var speed: int = TScript.value(arg(a, 1, "0")) if with_speed else 0
	var color: Color = Color.WHITE if mode >= 2 else Color.BLACK
	var covered: bool = mode == 1 or mode == 3
	return wait_tween(ctx.runner.fade_screen(color, covered, fade_seconds(speed)))


static func _warp(ctx: TScriptContext, a: PackedStringArray, silent: bool) -> Variant:
	var scene: String = TScript.map_scene_path(arg(a, 0))
	if scene.is_empty():
		ctx.fail("warp: there is no map '%s' (TScript.maps or TScript.map_dirs)" % arg(a, 0))
		return null
	var player: TesseraPlayer = ctx.player()
	if ctx.immediate or ctx.map == null or player == null or player.actor == null:
		return null
	var warp_name: StringName = &""
	var cell: Vector2i = Vector2i(-1, -1)
	var has_cell: bool = false
	match a.size():
		1:
			pass
		2:
			var named: String = TPksProgram.unquote(arg(a, 1))
			if named.is_valid_int() or TScript.is_var_name(named):
				ctx.fail("warp: '%s' is not a named warp; use warp(MAP, X, Y) or the name of the warp node" % named)
			else:
				warp_name = StringName(named)
		3:
			cell = Vector2i(TScript.value(arg(a, 1)), TScript.value(arg(a, 2)))
			has_cell = true
		_:
			var first: String = TPksProgram.unquote(arg(a, 1))
			if not first.is_valid_int():
				warp_name = StringName(first)
			cell = Vector2i(TScript.value(arg(a, 2)), TScript.value(arg(a, 3)))
			has_cell = true
	if not silent and ctx.runner != null:
		var exit_sound: AudioStream = TScript.sound_stream("SE_EXIT")
		if exit_sound != null:
			ctx.runner.play_sound(exit_sound)
	TMessage.close()
	var travel: TMapTravel = TMapTravel.travel(ctx.map, scene, warp_name)
	if travel == null:
		ctx.fail("warp: the game is already travelling")
		return null
	if has_cell:
		travel.arrived.connect(_place_arrival.bind(ctx.tree(), cell, player.actor.facing), CONNECT_ONE_SHOT)
	return func() -> bool: return false


static func _place_arrival(_map_path: String, tree: SceneTree, cell: Vector2i, facing: int) -> void:
	var scene: Node = tree.current_scene
	var map: TesseraMap = scene as TesseraMap
	if map == null and scene != null:
		var found: Array[Node] = scene.find_children("*", "TesseraMap", true, false)
		map = found[0] as TesseraMap if not found.is_empty() else null
	if map == null or map.world == null or map.get_players().is_empty():
		return
	var player: TesseraPlayer = map.get_players()[0]
	if player.actor != null and map.grid.is_inside(cell):
		map.world.place_actor(player.actor, cell, facing)
		player.sync_view()


static func _special(ctx: TScriptContext, a: PackedStringArray, with_var: bool) -> Variant:
	var special_name: String = arg(a, 1 if with_var else 0)
	var handler: Callable = TScript.special(special_name)
	if not handler.is_valid():
		ctx.fail("unknown special '%s' (TScript.register_special)" % special_name)
		return null
	var result: Variant = handler.call(ctx)
	if with_var:
		TScript.set_var(arg(a, 0), int(result) if result is int or result is bool or result is float else 0)
	return result if result is Callable else null


static func _special_player_facing(ctx: TScriptContext) -> Variant:
	var player: TesseraPlayer = ctx.player()
	return player.actor.facing if player != null and player.actor != null else 0
