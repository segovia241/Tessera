extends SceneTree
## Builds the battle camera data of the pokebw2 module from the Black 2 / White 2 decompilation:
## `camera_tracks.json` (the camera commands of every move animation and of the effects the scene
## uses, with the waits that place them in time, keyed by Showdown move id) and `camera_shots.tres`
## (the preset shots projected onto the slot markers of `battle_scene.tscn`). Usage:
## `godot --headless --path . -s res://tools/pokebw2/battle/build_battle_camera.gd -- [pokebw2 dir]`
## Only commands that move the camera, or that the camera waits for, are kept; see
## docs/dev/pokebw2/BATTLE_CAMERA.md for the format.

const OUT_DIR: String = "res://addons/tessera_pokebw2/battle/camera/"
const SCENE_PATH: String = "res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn"
const MOVES_DEX: String = "res://addons/tessera_pokebw2/battle/showdown/dex_data/moves/"
const LAST_GEN5_MOVE: int = 559
## Frames a particle emitter is assumed to live when a Wait waits for particles: the scripts do not
## say, the particle files do. A Tessera estimate.
const PARTICLE_FRAMES: int = 30
## The longest a non-camera task (sprite moves, fades, background scrolls) is assumed to last.
const MAX_TASK_FRAMES: int = 180
const EFFECTS: Dictionary[String, int] = {
	"idle_0": 4, "leave_menu": 5, "command_single": 14, "command_double_a": 15, "command_double_b": 16,
	"move_menu_wide": 19, "idle_1": 27, "idle_2": 28, "idle_3": 29, "idle_4": 30, "idle_5": 31,
	"status_slp": 37, "status_psn": 38, "status_brn": 39, "status_frz": 40, "status_par": 41,
	"status_confusion": 42, "status_attract": 43, "stat_up": 48, "stat_down": 49,
}
## Switch-in (0x26d, effects/060.s) keeps only its camera: preset 15 over 24 frames, the entrance,
## preset 17 over 24. Its ball throw and the landing bumps of heavy Pokémon (relative camera moves
## that depend on the trainer and the species) are not reproduced.
const SWITCH_IN_OPS: Array = [["p", 1, 15, 24, 0, 0], ["w", 0], ["f", 30], ["p", 1, 17, 24, 0, 0], ["w", 0], ["e"]]
## The wild Pokémon's entrance (0x231, effects/000.s) keeps its camera: a cut to the foe's shot,
## held while B2W2 turns the view back from 45 degrees (20 frames) and the foe's colours come back
## (12), then the default framing over 20 frames with a brake of 20. The turn itself is not
## reproduced: the stage is flat.
const WILD_INTRO_OPS: Array = [["p", 0, 1, 0, 0, 0], ["f", 32], ["p", 1, 8, 20, 0, 20], ["w", 0], ["e"]]
## A trainer appearing as its battle opens (0x237, effects/006.s), timed on the real game (DeSmuME,
## from the start of the fade in from white): B2W2 shows a low view of the stage while the fade
## runs, cuts to the trainer close at frame 30 and pulls back to the default framing by frame 56.
## On the flat stage the low view cannot be drawn, so the camera holds the foe's shot for those 30
## frames (the trainer already there as a black shape) and goes to the default framing over 26.
const TRAINER_INTRO_OPS: Array = [["p", 0, 1, 0, 0, 0], ["f", 30], ["p", 1, 8, 26, 0, 8], ["w", 0], ["e"]]
## The player's Pokémon coming out as a wild battle opens: the view goes to its shot over 24 frames,
## holds its entrance (30) and comes back to the default framing over 24, the times of the switch-in
## camera. A Tessera choice: B2W2 pulls the view back to show the trainer throwing the Ball (0x232,
## effects/001.s), and this stage has no trainer.
const PLAYER_INTRO_OPS: Array = [["p", 1, 0, 24, 0, 8], ["w", 0], ["f", 30], ["p", 1, 8, 24, 0, 8], ["w", 0], ["e"]]
## A Ball thrown at a wild Pokémon (0x23a, effects/009.s) keeps its camera up to the Ball closing:
## the default framing over 10 frames, a slow push toward the target (200 frames) while the Ball
## flies (40), then the target's shot over 10. B2W2 makes that last step a camera move relative to
## where the push has got to; on the flat stage it is the target's own shot, which keeps the Ball
## and the Pokémon in view. The scene brings the default framing back when the capture is over (40
## frames caught, 20 when the Pokémon breaks out).
const BALL_OPS: Array = [["p", 1, 8, 10, 0, 8], ["w", 0], ["p", 1, 11, 200, 0, 0], ["f", 41], ["p", 1, 11, 10, 0, 0], ["w", 0], ["e"]]
const KEPT_VARS: PackedInt32Array = [18, 19, 39, 53, 54, 56]

var _constants: Dictionary[String, int] = {}
var _move_nums: Dictionary[String, int] = {}
var _ids_by_num: Dictionary[int, PackedStringArray] = {}
var _errors: int = 0
var _targets: Dictionary = {}


class Parsed:
	extends RefCounted
	var ops: Array = []
	var entries: PackedInt32Array = PackedInt32Array()
	var change: Array[int] = []
	var camera_ops: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var root_dir: String = args[0] if args.size() > 0 else OS.get_environment("HOME").path_join("Documents/GitHub/pokebw2")
	var anim_dir: String = root_dir.path_join("res/battle/animations")
	if not DirAccess.dir_exists_absolute(anim_dir.path_join("moves")):
		printerr("build_battle_camera: no %s" % anim_dir)
		quit(2)
		return
	_read_constants(root_dir.path_join("include/asm/btlv_effvm.inc"))
	_read_dex()
	var files: PackedStringArray = DirAccess.get_files_at(anim_dir.path_join("moves"))
	var move_files: Dictionary[int, String] = {}
	for file: String in files:
		if not file.ends_with(".s"):
			continue
		var path: String = anim_dir.path_join("moves").path_join(file)
		var header: String = FileAccess.get_file_as_string(path).get_slice("\n", 0)
		var found: RegExMatch = RegEx.create_from_string("^// (MOVE_[A-Z0-9_]+)'s animation: member (\\d+)").search(header)
		if found == null:
			continue
		var num: int = int(found.get_string(2))
		_move_nums[found.get_string(1)] = num
		move_files[num] = path
	var moves: Dictionary = {}
	var with_camera: int = 0
	var nums: Array[int] = []
	nums.assign(move_files.keys())
	nums.sort()
	for num: int in nums:
		if num <= 0 or num > LAST_GEN5_MOVE or not _ids_by_num.has(num):
			continue
		var parsed: Parsed = _parse(move_files[num])
		if parsed.camera_ops > 0:
			with_camera += 1
		var track: Dictionary = {"ops": parsed.ops, "entries": Array(parsed.entries)}
		for id: String in _ids_by_num[num]:
			moves[id] = track
	var effects: Dictionary = {}
	for key: String in EFFECTS:
		var parsed: Parsed = _parse(anim_dir.path_join("effects/%03d.s" % EFFECTS[key]))
		effects[key] = {"ops": parsed.ops, "entries": Array(parsed.entries)}
	effects["switch_in"] = {"ops": SWITCH_IN_OPS, "entries": [0]}
	effects["wild_intro"] = {"ops": WILD_INTRO_OPS, "entries": [0]}
	effects["trainer_intro"] = {"ops": TRAINER_INTRO_OPS, "entries": [0]}
	effects["player_intro"] = {"ops": PLAYER_INTRO_OPS, "entries": [0]}
	effects["ball"] = {"ops": BALL_OPS, "entries": [0]}
	var targets: Dictionary = _targets
	var data: Dictionary = {"source": "pokebw2 res/battle/animations", "moves": moves, "effects": effects, "targets": targets}
	var out: FileAccess = FileAccess.open(OUT_DIR + "camera_tracks.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(data, "", true, false) + "\n")
	out.close()
	print("build_battle_camera: %d Showdown moves with a B2W2 track (%d B2W2 scripts with camera commands), %d effects, %d targets" % [moves.size(), with_camera, effects.size(), targets.size()])
	_write_shots()
	quit(1 if _errors > 0 else 0)


func _read_dex() -> void:
	var num_re: RegEx = RegEx.create_from_string("(?m)^num = (-?\\d+)$")
	var id_re: RegEx = RegEx.create_from_string("(?m)^id = &\"([a-z0-9]+)\"$")
	var target_re: RegEx = RegEx.create_from_string("(?m)^target = \"([A-Za-z]+)\"$")
	for file: String in DirAccess.get_files_at(MOVES_DEX):
		if not file.ends_with(".tres"):
			continue
		var text: String = FileAccess.get_file_as_string(MOVES_DEX + file)
		var id_match: RegExMatch = id_re.search(text)
		if id_match == null:
			continue
		var id: String = id_match.get_string(1)
		var target_match: RegExMatch = target_re.search(text)
		_targets[id] = target_match.get_string(1) if target_match != null else "normal"
		var num_match: RegExMatch = num_re.search(text)
		var num: int = int(num_match.get_string(1)) if num_match != null else 0
		if not _ids_by_num.has(num):
			_ids_by_num[num] = PackedStringArray()
		_ids_by_num[num].append(id)


func _read_constants(path: String) -> void:
	_constants["FALSE"] = 0
	_constants["TRUE"] = 1
	var set_re: RegEx = RegEx.create_from_string("^\\s*\\.set\\s+([A-Z0-9_]+),\\s*(\\S+)")
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		var found: RegExMatch = set_re.search(line)
		if found != null:
			_constants[found.get_string(1)] = _number(found.get_string(2))


func _number(text: String) -> int:
	var value: String = text.strip_edges()
	if _constants.has(value):
		return _constants[value]
	if _move_nums.has(value):
		return _move_nums[value]
	var negative: bool = value.begins_with("-")
	if negative:
		value = value.substr(1)
	var result: int = value.hex_to_int() if value.begins_with("0x") else int(value)
	return -result if negative else result


func _fx(text: String) -> float:
	return float(_number(text)) / 4096.0


func _parse(path: String) -> Parsed:
	var parsed: Parsed = Parsed.new()
	var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
	var labels: Dictionary[String, int] = {}
	var variant_labels: PackedStringArray = PackedStringArray()
	var jumps: Array[Array] = []
	var label_re: RegEx = RegEx.create_from_string("^([A-Za-z_][A-Za-z0-9_]*):\\s*$")
	var command_re: RegEx = RegEx.create_from_string("^\\s+([A-Za-z]+)\\s*(.*)$")
	var yielding: bool = true
	var clock: int = 0
	var emitted: int = 0
	var camera_end: int = 0
	var ends: Dictionary[String, int] = {"mcss": 0, "particles": 0, "bg": 0, "fade": 0}
	for raw: String in lines:
		var line: String = raw.get_slice("//", 0)
		if line.strip_edges().is_empty():
			continue
		var label: RegExMatch = label_re.search(line)
		if label != null:
			emitted = _gap(parsed, clock, emitted)
			labels[label.get_string(1)] = parsed.ops.size()
			continue
		var found: RegExMatch = command_re.search(line)
		if found == null:
			continue
		var command: String = found.get_string(1)
		var args: PackedStringArray = PackedStringArray()
		for part: String in found.get_string(2).split(","):
			if not part.strip_edges().is_empty():
				args.append(part.strip_edges())
		match command:
			"ScriptHeader", "balign":
				continue
			"ScriptVariant":
				variant_labels.append(args[0])
				continue
			"CameraMovePreset":
				emitted = _gap(parsed, clock, emitted)
				var frames: int = _number(args[2])
				var step_wait: int = _number(args[3])
				parsed.ops.append(["p", _number(args[0]), _number(args[1]), frames, step_wait, _number(args[4])])
				parsed.camera_ops += 1
				if _number(args[0]) != 0:
					camera_end = maxi(camera_end, clock + _move_ticks(frames, step_wait, _number(args[4])))
			"CameraMove":
				emitted = _gap(parsed, clock, emitted)
				var frames: int = _number(args[7])
				var step_wait: int = _number(args[8])
				parsed.ops.append(["m", _number(args[0]), _fx(args[1]), _fx(args[2]), _fx(args[3]), _fx(args[4]), _fx(args[5]), _fx(args[6]), frames, step_wait, _number(args[9])])
				parsed.camera_ops += 1
				if _number(args[0]) != 0:
					camera_end = maxi(camera_end, clock + _move_ticks(frames, step_wait, _number(args[9])))
			"CameraShake":
				emitted = _gap(parsed, clock, emitted)
				var frames: int = _number(args[3])
				var step_wait: int = _number(args[4])
				var count: int = _number(args[5])
				parsed.ops.append(["s", _number(args[0]), _fx(args[1]), frames, step_wait, count])
				parsed.camera_ops += 1
				camera_end = maxi(camera_end, clock + 4 * count * maxi(frames, 1) * (step_wait + 1))
			"CameraSave":
				emitted = _gap(parsed, clock, emitted)
				parsed.ops.append(["save"])
			"McssCameraMode":
				emitted = _gap(parsed, clock, emitted)
				parsed.ops.append(["cm", _number(args[0]), _number(args[1])])
			"McssScale", "McssScaleTo":
				var targets: int = _number(args[0])
				var side: int = [_constants["EFFVM_ALL"], _constants["EFFVM_PLAYER_SIDE"], _constants["EFFVM_ENEMY_SIDE"]].find(targets)
				if side >= 0 and _number(args[1]) == 1:
					emitted = _gap(parsed, clock, emitted)
					parsed.ops.append(["sc", side, _fx(args[2]), _number(args[4]), _number(args[5])])
				ends["mcss"] = maxi(ends["mcss"], clock + _task(_times(args, 4, 5, 6)))
			"McssMoveXY", "McssRotate", "TrainerMove":
				var base: int = 5 if command == "TrainerMove" else 4
				ends["mcss"] = maxi(ends["mcss"], clock + _task(_times(args, base, base + 1, base + 2)))
			"McssCircle":
				ends["mcss"] = maxi(ends["mcss"], clock + _task(PARTICLE_FRAMES))
			"McssShake":
				ends["mcss"] = maxi(ends["mcss"], clock + _task(_number(args[5])))
			"McssPalFade":
				ends["mcss"] = maxi(ends["mcss"], clock + _task((absi(_number(args[2]) - _number(args[1])) + 1) * (_number(args[3]) + 1)))
			"PaletteFade":
				ends["fade"] = maxi(ends["fade"], clock + _task((absi(_number(args[2]) - _number(args[1])) + 1) * (_number(args[3]) + 1)))
			"BgMove":
				ends["bg"] = maxi(ends["bg"], clock + _task(_times(args, 3, 4, 5)))
			"BgWave":
				ends["bg"] = maxi(ends["bg"], clock + _task(_number(args[3])))
			"EmitterAdd", "EmitterAddAt", "EmitterAddOrtho", "EmitterAddAll":
				ends["particles"] = maxi(ends["particles"], clock + _task(PARTICLE_FRAMES))
			"EmitterMove", "EmitterMoveOrtho", "EmitterMoveFrom", "EmitterMoveFromOrtho", "OrbitEmitters", "OrbitEmittersAlt":
				ends["particles"] = maxi(ends["particles"], clock + _task(PARTICLE_FRAMES))
			"SetYield":
				yielding = _number(args[0]) != 0
			"WaitFrames":
				clock += _number(args[0])
				continue
			"Wait":
				var kind: int = _number(args[0])
				var start: int = clock
				var others: int = 0
				if kind == _constants["EFFVM_WAIT_ALL"]:
					others = maxi(maxi(ends["mcss"], ends["particles"]), maxi(ends["bg"], ends["fade"]))
				elif kind == _constants["EFFVM_WAIT_MCSS"]:
					others = ends["mcss"]
				elif kind == _constants["EFFVM_WAIT_PARTICLES"]:
					others = ends["particles"]
				elif kind == _constants["EFFVM_WAIT_BG"]:
					others = ends["bg"]
				elif kind != _constants["EFFVM_WAIT_CAMERA"]:
					others = ends["fade"]
				var camera: bool = kind <= _constants["EFFVM_WAIT_CAMERA"]
				if camera:
					emitted = _gap(parsed, clock, emitted)
					parsed.ops.append(["w", maxi(0, others - start)])
					clock = maxi(maxi(start, others), camera_end) + 1
					emitted = clock
				else:
					clock = maxi(start, others) + 1
				continue
			"SetVar":
				var variable: int = _number(args[0])
				if variable in KEPT_VARS:
					emitted = _gap(parsed, clock, emitted)
					parsed.ops.append(["v", variable, _number(args[1])])
			"IfVarConst":
				emitted = _gap(parsed, clock, emitted)
				jumps.append([parsed.ops.size(), args[3]])
				parsed.ops.append(["if", _number(args[0]), _number(args[1]), _number(args[2]), -1])
			"Jump":
				emitted = _gap(parsed, clock, emitted)
				jumps.append([parsed.ops.size(), args[0]])
				parsed.ops.append(["j", -1])
			"ChangeScript":
				emitted = _gap(parsed, clock, emitted)
				var target: int = _number(args[0])
				var ids: PackedStringArray = _ids_by_num.get(target, PackedStringArray())
				parsed.ops.append(["cs", ids[0] if not ids.is_empty() else ""])
			"End":
				emitted = _gap(parsed, clock, emitted)
				parsed.ops.append(["e"])
				clock += 1
				emitted = clock
				continue
		if yielding:
			clock += 1
	for jump: Array in jumps:
		var at: int = int(jump[0])
		var name: String = str(jump[1])
		if not labels.has(name):
			printerr("build_battle_camera: %s: no label %s" % [path, name])
			_errors += 1
			continue
		var op: Array = parsed.ops[at]
		op[op.size() - 1] = labels[name]
	for name: String in variant_labels:
		parsed.entries.append(int(labels.get(name, 0)))
	return parsed


func _task(frames: int) -> int:
	return clampi(frames, 0, MAX_TASK_FRAMES)


func _gap(parsed: Parsed, clock: int, emitted: int) -> int:
	if clock > emitted:
		parsed.ops.append(["f", clock - emitted])
	return maxi(clock, emitted)


func _times(args: PackedStringArray, frames_at: int, wait_at: int, times_at: int) -> int:
	if args.size() <= times_at:
		return 0
	return maxi(_number(args[frames_at]), 0) * (maxi(_number(args[wait_at]), 0) + 1) * maxi(_number(args[times_at]), 1)


static func _move_ticks(frames: int, step_wait: int, brake: int) -> int:
	var steps: int = frames
	if brake > 0 and brake <= frames:
		steps = 2 * frames - brake + 1
	return maxi(steps, 1) * (step_wait + 1)


func _write_shots() -> void:
	var scene: TBattleScene = (load(SCENE_PATH) as PackedScene).instantiate() as TBattleScene
	var shots: TBattleCameraShots = TBattleCameraShots.new()
	for layout: TBattleLayout in scene.layouts:
		var rig: TBattleCameraRig = TBattleCamera.rig_for(layout)
		if rig == null:
			continue
		var names: Array[StringName] = TBattleCameraRig.SINGLES_SHOTS if layout.per_side <= 1 else TBattleCameraRig.DOUBLES_SHOTS
		var table: Dictionary[StringName, TBattleCameraFrame] = {}
		for shot: StringName in names:
			var frame: TBattleCameraFrame = rig.shot_frame(shot)
			frame.focus = frame.focus.snappedf(0.01)
			frame.zoom = snappedf(frame.zoom, 0.0001)
			table[shot] = frame
			print("  %s %s: focus %s zoom %.4f" % ["singles" if layout.per_side <= 1 else "doubles", shot, frame.focus, frame.zoom])
		if layout.per_side <= 1:
			shots.singles = table
		else:
			shots.doubles = table
	scene.free()
	var error: Error = ResourceSaver.save(shots, OUT_DIR + "camera_shots.tres")
	if error != OK:
		printerr("build_battle_camera: cannot save camera_shots.tres: %s" % error_string(error))
		_errors += 1
