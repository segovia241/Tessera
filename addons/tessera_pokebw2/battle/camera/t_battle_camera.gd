class_name TBattleCamera
extends Node
## Black 2 / White 2's battle camera on Tessera's 2D stage. It only moves `stage` (position and
## scale) and the size of the slots; the HUD never moves. Moves and effects play B2W2's camera
## commands from `tracks` (built from the decompilation by `tools/pokebw2/battle/build_battle_camera.gd`)
## with B2W2's presets (`TBattleCameraPresets`), the frames of `shots` and the step and brake of
## `TBattleCameraMover`, at a fixed 60 ticks per second scaled by `speed` (0 plays everything at
## once). While the player chooses, the camera frames the active Pokémon and, after `idle_ticks`,
## wanders as B2W2 does. At rest it does not process. In the editor the stage keeps its saved
## (default) framing: nothing here runs there.

signal shot_started(shot: StringName)
signal track_finished

const TICK: float = 1.0 / 60.0
const MCSS_FLAT: int = 0
const MCSS_DEPTH: int = 1
const VAR_ATTACKER_VANISH: int = 18
const VAR_ATTACKER_SIDE: int = 19
const VAR_BATTLE_STYLE: int = 39
const VAR_MCSS_SCALED: int = 53
const VAR_CAMERA_SAVED: int = 54
const VAR_CAMERA_LOCKED: int = 56
## B2W2's sprite scales on the wide shot (`ScaleAllMcss(0xa66, 0xb9a)`): player side, foe side.
const WIDE_SCALE_PLAYER: float = 0xa66 / 4096.0
const WIDE_SCALE_FOE: float = 0xb9a / 4096.0
const IDLE_EFFECTS: PackedStringArray = ["idle_0", "idle_1", "idle_2", "idle_3", "idle_4", "idle_5"]
## Moves whose animation keeps the HP boxes (`btlv_effvm.c:618`).
const KEEP_GAUGES: PackedStringArray = ["transform", "mirrormove", "naturepower"]
## DS pixels a Pokémon's sprite reaches past its anchor at the default camera's depth (B2W2's
## sprites are 96 px cells around the anchor); scaled by depth, so a nearer Pokémon reaches further.
const OUT_OF_VIEW_MARGIN: float = 64.0
const DS_HALF_WIDTH: float = 128.0

@export var stage: Node2D
## The stage area its art covers (backdrop and ground, stage coordinates). The view never shows
## beyond it: B2W2's preset shots, the command framing and the idle wanders all fit in the
## default art; moves whose own camera moves go further are held at its edge. Empty: no limit.
@export var bounds: Rect2 = Rect2()
@export var shots: TBattleCameraShots
@export var tracks: JSON
@export var enabled: bool = true
## Pixel art stays 1:1: the camera only pans the stage; its zoom and the sides' sizes stay at 1.
@export var pixel_perfect: bool = true
## With `pixel_perfect`, where B2W2's screen of a close-up lies in the taller screen left by not
## zooming in: 0 at the top (what falls from the top of B2W2's screen comes from the top of this
## one), 0.5 in the middle, 1 at the bottom.
@export_range(0.0, 1.0, 0.01) var close_up_anchor: float = 0.5
## Ticks without a screen change before the camera starts wandering in the command menus.
@export var idle_ticks: int = 900
## Camera of moves that have no B2W2 track (newer than Gen 5): in for `fallback_frames` with
## brake `fallback_brake`, `fallback_hold` ticks on the shot, back to the default framing.
@export var fallback_frames: int = 16
@export var fallback_brake: int = 8
@export var fallback_hold: int = 30
## B2W2 zooms in a little on the active Pokémon while the player chooses (its menus are on the other
## screen). Tessera shows the menus over the stage, where that zoom hides the Pokémon behind its HP
## box and cuts big foes, so by default, while a menu is open, it neither zooms in nor raises the
## stage; it keeps the sideways pan in singles only (in doubles that pan slides the other near
## Pokémon under the HP boxes).
@export var menu_zoom_in: bool = false
## The idle wanders (0x235, 0x24c-0x250) follow B2W2's paths and times as 2D pans and zooms, each
## move easing in and out, and sweep the whole stage although `menu_zoom_in` holds the menu framing:
## they start from the framing shown and come back to it, and when one is cut the view eases back
## into the menu framing over `wander_release` ticks. Off: B2W2's linear steps and brake, kept inside
## the menu framing.
@export var wander_smooth: bool = true
@export var wander_release: int = 16
## The wander goes on while the player goes through the menus (a Tessera choice); the choice takes
## the camera back to the default framing (`leave_menu`), as B2W2. Off: B2W2's cuts at each menu
## (command screen, doubles move screen).
@export var wander_through_menus: bool = true
## B2W2's camera is a perspective one: in the foe close-ups (`sCamPosSingleEnemy`,
## `sCamPosEnemy1`, `sCamPosEnemy2` of `btlv_effvm.c`, the presets of `BtlvEffvm_CmdCameraMovePreset`
## and Tessera's `focus` on a foe) it stands right over the player's Pokémon, which leave its view;
## nothing hides them, they are simply not on screen. The flat stage keeps them on screen, so a
## Pokémon whose B2W2 anchor falls off B2W2's screen for the shot the camera goes to fades out over
## the camera's move and back in when it comes back (`OUT_OF_VIEW_MARGIN`). Off: everyone stays.
@export var hide_out_of_view: bool = true

var speed: float = 1.0
var per_side: int = 1
var layout: TBattleLayout = null
var rig: TBattleCameraRig = null
var mover: TBattleCameraMover = TBattleCameraMover.new()
var camera_saved: bool = false
var camera_locked: bool = false
var camera_reset: bool = false
var mcss_scaled: bool = false
var mcss_mode: int = MCSS_DEPTH
var saved_state: Vector3 = Vector3(320.0, 180.0, 1.0)

var _slots: Array[TBattleSlot] = []
var _views: PackedInt32Array = PackedInt32Array()
var _flat: Array[bool] = []
var _side_scale: PackedFloat64Array = PackedFloat64Array([1.0, 1.0])
var _side_goal: PackedFloat64Array = PackedFloat64Array([1.0, 1.0])
var _side_step: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
var _scale_wait: PackedInt32Array = PackedInt32Array([0, 0])
var _scale_wait_reset: PackedInt32Array = PackedInt32Array([0, 0])
var _shake_x: Vector2 = Vector2.ZERO
var _shake_y: Vector2 = Vector2.ZERO
var _default_state: Vector3 = Vector3(320.0, 180.0, 1.0)
var _rig_default: Vector3 = Vector3(320.0, 180.0, 1.0)
var _moves: Dictionary = {}
var _effects: Dictionary = {}
var _targets: Dictionary = {}

var _ops: Array = []
var _pc: int = 0
var _running: bool = false
var _wait_ticks: int = 0
var _wait_camera: bool = false
var _attacker: int = TBattleCameraRig.POS_NONE
var _defender: int = TBattleCameraRig.POS_NONE
var _target: int = TBattleCameraPresets.TARGET_SELECTED
var _attacker_slot: TBattleSlot = null
var _accumulated: float = 0.0
var _idle_on: bool = false
var _idle_timer: int = 0
var _idle_last: int = -1
var _idle_playing: bool = false
var _free_on: bool = false
var _free_left: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _pair: PackedVector3Array = PackedVector3Array([TBattleCameraRig.DEFAULT_POS, TBattleCameraRig.DEFAULT_TARGET])
var _saved_pair: PackedVector3Array = PackedVector3Array([TBattleCameraRig.DEFAULT_POS, TBattleCameraRig.DEFAULT_TARGET])
var _seen: PackedFloat64Array = PackedFloat64Array()
var _seen_step: PackedFloat64Array = PackedFloat64Array()


func _ready() -> void:
	set_process(false)
	if tracks != null and tracks.data is Dictionary:
		var data: Dictionary = tracks.data
		_moves = data.get("moves", {})
		_effects = data.get("effects", {})
		_targets = data.get("targets", {})


## The rig of a layout: its slot markers (stage coordinates) on B2W2's anchors.
static func rig_for(value: TBattleLayout) -> TBattleCameraRig:
	if value == null:
		return null
	var near: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
	var far: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
	for slot: TBattleSlot in value.slots():
		var at: Vector2 = value.position + slot.position
		if slot.index > 1:
			continue
		if slot.near:
			near[slot.index] = at
		else:
			far[slot.index] = at
	if value.per_side <= 1:
		return TBattleCameraRig.for_singles(near[0], far[0])
	return TBattleCameraRig.for_doubles(near[0], far[0], near[1], far[1])


## B2W2's view position of a slot (`TBattleCameraRig.POS_*`).
static func view_of(slot: TBattleSlot, slots_per_side: int) -> int:
	if slot == null:
		return TBattleCameraRig.POS_NONE
	if slots_per_side <= 1:
		return TBattleCameraRig.POS_SINGLE_PLAYER if slot.near else TBattleCameraRig.POS_SINGLE_ENEMY
	var base: int = TBattleCameraRig.POS_PLAYER_1 if slot.near else TBattleCameraRig.POS_ENEMY_1
	return base + 2 * mini(slot.index, 1)


## Frames the stage for `value` and puts the camera on its default framing at once.
func setup(value: TBattleLayout) -> void:
	_stop_track()
	layout = value
	per_side = value.per_side if value != null else 1
	rig = rig_for(value)
	for slot: TBattleSlot in _slots:
		if is_instance_valid(slot):
			slot.modulate.a = 1.0
	_slots.clear()
	_views.clear()
	_flat.clear()
	_seen.clear()
	_seen_step.clear()
	if value != null:
		for slot: TBattleSlot in value.slots():
			_slots.append(slot)
			_views.append(view_of(slot, per_side))
			_flat.append(true)
			_seen.append(1.0)
			_seen_step.append(0.0)
	_pair = PackedVector3Array([TBattleCameraRig.DEFAULT_POS, TBattleCameraRig.DEFAULT_TARGET])
	_saved_pair = _pair
	if rig != null:
		_shake_x = rig.shake_pixels(1)
		_shake_y = rig.shake_pixels(0)
		_rig_default = rig.shot_frame(TBattleCameraRig.SHOT_DEFAULT).to_state()
	_default_state = frame(TBattleCameraRig.SHOT_DEFAULT).to_state()
	mover.stop()
	mover.cut(_default_state)
	camera_saved = false
	camera_locked = false
	camera_reset = false
	mcss_scaled = false
	mcss_mode = MCSS_DEPTH
	for i: int in 2:
		_side_scale[i] = 1.0
		_side_goal[i] = 1.0
		_side_step[i] = 0.0
	_idle_on = false
	_idle_playing = false
	_free_on = false
	_free_left = 0
	_apply()
	_update_processing()


func frame(shot: StringName) -> TBattleCameraFrame:
	var found: TBattleCameraFrame = shots.frame(per_side, shot) if shots != null else null
	if found != null:
		return found
	if rig != null:
		return rig.shot_frame(shot)
	return TBattleCameraFrame.new()


func is_busy() -> bool:
	return _running or mover.is_moving()


func is_at_default() -> bool:
	return not mover.is_moving() and mover.state().is_equal_approx(_default_state)


func has_track(move_id: String) -> bool:
	return _moves.has(move_id)


func target_of(move_id: String) -> String:
	return str(_targets.get(move_id, "normal"))


## Whether a move's animation hides the HP boxes (all but Transform, Mirror Move, Nature Power).
static func hides_gauges(move_id: String) -> bool:
	return not KEEP_GAUGES.has(move_id)


## Plays the camera of a move animation and returns when it ends. `variant` picks the script's
## variant (two-turn moves: 0 charges, 1 strikes). Moves without a track use the fallback.
func play_move(move_id: String, attacker: TBattleSlot, defender: TBattleSlot, variant: int = 0) -> void:
	_end_idle()
	await _wait_free()
	var target_name: String = target_of(move_id)
	_prepare(attacker, defender, TBattleCameraPresets.target_of(target_name))
	var track: Dictionary = _moves.get(move_id, {})
	if track.is_empty():
		_start(_fallback_ops(target_name), 0)
	else:
		_start_track(track, variant)
	if _running:
		await track_finished


## Plays a per-slot effect's camera (`stat_up`, `stat_down`, `switch_in`, `status_par`...).
func play_effect(key: String, slot: TBattleSlot) -> void:
	_end_idle()
	await _wait_free()
	_prepare(slot, null, TBattleCameraPresets.TARGET_SELECTED)
	var track: Dictionary = _effects.get(key, {})
	if track.is_empty():
		return
	_start_track(track, 0)
	if _running:
		await track_finished


## Plays an effect's camera that goes from one Pokémon to another (`ball`: from the player's to the
## wild one the Ball is thrown at).
func play_effect_between(key: String, attacker: TBattleSlot, defender: TBattleSlot) -> void:
	_end_idle()
	await _wait_free()
	_prepare(attacker, defender, TBattleCameraPresets.TARGET_SELECTED)
	var track: Dictionary = _effects.get(key, {})
	if track.is_empty():
		return
	_start_track(track, 0)
	if _running:
		await track_finished


## A short focus on a Pokémon for effects B2W2 does not have (Mega Evolution, Primal Reversion,
## Dynamax, Terastallization): a Tessera choice. `focus` goes to the attacker shot, `release`
## goes back to the default framing.
func focus(slot: TBattleSlot) -> void:
	_end_idle()
	await _wait_free()
	_prepare(slot, null, TBattleCameraPresets.TARGET_USER)
	_start([["p", 1, TBattleCameraPresets.ATTACKER, fallback_frames, 0, fallback_brake], ["w", 0], ["e"]], 0)
	if _running:
		await track_finished


## B2W2's relative `CameraMove` (mode 2): the position and the target move by `offset` world units
## over `frames` frames, without a brake (effect 0x270 pans 1 unit as a beaten trainer comes back).
func move_by(offset: Vector3, frames: int) -> void:
	_end_idle()
	await _wait_free()
	_prepare(null, null, TBattleCameraPresets.TARGET_SELECTED)
	_start([["m", 2, offset.x, offset.y, offset.z, offset.x, offset.y, offset.z, frames, 0, 0], ["w", 0], ["e"]], 0)
	if _running:
		await track_finished


func release(frames: int = -1, brake: int = -1) -> void:
	await _wait_free()
	_start([["p", 1, TBattleCameraPresets.DEFAULT, fallback_frames if frames < 0 else frames, 0, fallback_brake if brake < 0 else brake], ["w", 0], ["e"]], 0)
	if _running:
		await track_finished


## The command menu opened for `slot`: B2W2's 0x23f (singles) or 0x240 / 0x241 (doubles), a short
## pan to the active Pokémon that is then saved; the idle wander starts counting. A wander already
## playing goes on (a Tessera choice, see `_wandering`).
func command_select(slot: TBattleSlot) -> void:
	if _wandering():
		return
	_stop_idle()
	var key: String = "command_single"
	if per_side > 1:
		key = "command_double_b" if slot != null and slot.index > 0 else "command_double_a"
	_idle_on = true
	_prepare(slot, null, TBattleCameraPresets.TARGET_SELECTED)
	_start_track(_effects.get(key, {}), 0)
	_update_processing()


## The move menu opened: in doubles, B2W2's 0x244 (wide over 16 frames, sprites scaled down). A
## wander already playing goes on instead.
func move_menu() -> void:
	if _wandering():
		return
	_stop_idle()
	_idle_on = true
	if per_side > 1:
		_prepare(null, null, TBattleCameraPresets.TARGET_SELECTED)
		_start_track(_effects.get("move_menu_wide", {}), 0)
	_update_processing()


## Another choosing screen opened (party, targets): the count starts again; a wander already
## playing goes on.
func menu_changed() -> void:
	if _wandering():
		return
	_stop_idle()
	_idle_on = true
	_update_processing()


## The player chose: B2W2's 0x236, back to the default framing over 16 frames, sprite scale reset,
## from wherever the camera is, a wander included (it goes on through the menus, not past the
## choice), so the move's animation starts from the default framing (`wait_free`).
func leave_menu() -> void:
	var was_idle: bool = _idle_on or _idle_playing
	_stop_idle()
	_idle_on = false
	if not was_idle and is_at_default() and not mcss_scaled and not camera_saved:
		_update_processing()
		return
	_prepare(null, null, TBattleCameraPresets.TARGET_SELECTED)
	_start_track(_effects.get("leave_menu", {}), 0)
	_update_processing()


## A move animation scene (`TBw2MoveAnimation`) runs the camera itself, command by command, instead
## of a track: `begin_script` sets who attacks whom, `script_op` runs one camera command of a track
## (`["p", ...]` a preset, `["m", ...]` a move, `["s", ...]` a shake) and `script_stopped` is called
## once a wait of the script has seen the camera stop (`BtlvEffvm_WaitNative`).
func begin_script(attacker: TBattleSlot, defender: TBattleSlot, move_id: String) -> void:
	_end_idle()
	_stop_track()
	_prepare(attacker, defender, TBattleCameraPresets.target_of(target_of(move_id)))


func script_op(op: Array) -> void:
	if not enabled or rig == null:
		return
	_exec(op)
	if speed <= 0.0:
		mover.finish()
		_finish_scales()
		_apply()
	_update_processing()


func script_stopped() -> void:
	_camera_stopped()


func is_moving() -> bool:
	return enabled and rig != null and (mover.is_moving() or _scaling())


## Waits for the camera command playing (the way back to the default framing after a choice), so
## an animation starts from where it ends.
func wait_free() -> void:
	await _wait_free()


## Effects wait for the one playing, as B2W2 queues them (`BtlvEffect_DelayedMoveTask`).
func _wait_free() -> void:
	while _running:
		await track_finished


## Advances the camera by `count` ticks (tests and manual stepping).
func step_ticks(count: int) -> void:
	for i: int in count:
		_tick()


func _process(delta: float) -> void:
	_accumulated += delta * maxf(speed, 0.0)
	while _accumulated >= TICK:
		_accumulated -= TICK
		_tick()
	_update_processing()


func _tick() -> void:
	mover.tick()
	if _free_left > 0:
		_free_left -= 1
	_tick_scales()
	_tick_seen()
	if _running:
		_run()
	elif _idle_on:
		if _idle_playing:
			_next_idle()
		elif _idle_timer < idle_ticks:
			_idle_timer += 1
		else:
			_next_idle()
	_apply()


func _update_processing() -> void:
	var active: bool = enabled and speed > 0.0 and (_running or mover.is_moving() or _scaling() or _fading() or _idle_on or _free_left > 0)
	if not active:
		_accumulated = 0.0
	set_process(active)


func _fading() -> bool:
	for step: float in _seen_step:
		if step != 0.0:
			return true
	return false


func _scaling() -> bool:
	return _side_scale[0] != _side_goal[0] or _side_scale[1] != _side_goal[1]


func _prepare(attacker: TBattleSlot, defender: TBattleSlot, target: int) -> void:
	_attacker_slot = attacker
	_attacker = view_of(attacker, per_side)
	_defender = view_of(defender, per_side)
	_target = target
	mcss_mode = MCSS_DEPTH


func _fallback_ops(target_name: String) -> Array:
	var preset: int = TBattleCameraPresets.DEFENDER
	match target_name:
		"self", "allySide", "allyTeam", "allies", "adjacentAllyOrSelf":
			preset = TBattleCameraPresets.ATTACKER
		"allAdjacent", "allAdjacentFoes", "all":
			preset = TBattleCameraPresets.WIDE if per_side > 1 else TBattleCameraPresets.DEFENDER
	return [
		["p", 1, preset, fallback_frames, 0, fallback_brake], ["w", 0], ["f", fallback_hold],
		["p", 1, TBattleCameraPresets.DEFAULT, fallback_frames, 0, fallback_brake], ["w", 0], ["e"],
	]


func _start_track(track: Dictionary, variant: int) -> void:
	if track.is_empty():
		return
	var entries: Array = track.get("entries", [0])
	var entry: int = int(entries[variant]) if variant >= 0 and variant < entries.size() else int(entries[0]) if not entries.is_empty() else 0
	_start(track.get("ops", []), entry)


func _start(ops: Array, entry: int) -> void:
	if not enabled or rig == null:
		return
	_stop_track()
	_ops = ops
	_pc = entry
	_wait_ticks = 0
	_wait_camera = false
	_running = true
	if speed <= 0.0:
		_run_instant()
		return
	_run()
	_update_processing()


func _stop_track() -> void:
	if _running:
		_running = false
		_ops = []
		track_finished.emit()


## Whether an idle wander is playing and the choosing screens leave it alone: B2W2 cuts it on the
## command screen, the doubles move screen and on choosing (0x236); Tessera lets it go on through
## every menu (Fight, Pokémon, Bag, Info, targets) and the choice, and ends it only when a move or an
## effect uses the camera (`_end_idle`). `wander_through_menus` off: B2W2's cuts.
func _wandering() -> bool:
	return wander_through_menus and _idle_playing


## A move or an effect takes the camera: the wander and the idle count end, and the view eases out of
## the menu framing (`wander_release`) as the track starts from where the wander was.
func _end_idle() -> void:
	_stop_idle()
	_idle_on = false


func _stop_idle() -> void:
	_idle_timer = 0
	if _free_on:
		_free_on = false
		_free_left = wander_release if speed > 0.0 else 0
	if _idle_playing:
		_idle_playing = false
		if _running:
			_running = false
			_ops = []
		mover.stop()


func _next_idle() -> void:
	if _effects.is_empty():
		_idle_on = false
		return
	var pick: int = _rng.randi_range(0, IDLE_EFFECTS.size() - 1)
	while pick == _idle_last:
		pick = _rng.randi_range(0, IDLE_EFFECTS.size() - 1)
	_idle_last = pick
	if wander_smooth and not _free_on:
		mover.stop()
		mover.cut(_shown(mover.state()))
		_free_on = true
		_free_left = 0
	_prepare(null, null, TBattleCameraPresets.TARGET_SELECTED)
	_idle_playing = true
	_start_track(_effects.get(IDLE_EFFECTS[pick], {}), 0)
	_idle_playing = _running


func _run_instant() -> void:
	var guard: int = 0
	while _running and guard < 100000:
		guard += 1
		_wait_ticks = 0
		if _wait_camera:
			mover.finish()
			_finish_scales()
			_wait_camera = false
			_camera_stopped()
		if _pc >= _ops.size():
			_end()
			break
		var op: Array = _ops[_pc]
		_pc += 1
		_exec(op)
	mover.finish()
	_finish_scales()
	_apply()


func _run() -> void:
	while _running:
		if _wait_ticks > 0:
			_wait_ticks -= 1
			return
		if _wait_camera:
			if mover.is_moving():
				return
			_wait_camera = false
			_camera_stopped()
		if _pc >= _ops.size():
			_end()
			return
		var op: Array = _ops[_pc]
		_pc += 1
		_exec(op)


func _end() -> void:
	_running = false
	_ops = []
	_idle_playing = false
	track_finished.emit()


func _camera_stopped() -> void:
	if camera_reset:
		camera_reset = false
		mcss_mode = MCSS_DEPTH
		_set_flat_all(true)


func _exec(op: Array) -> void:
	match str(op[0]):
		"p":
			_preset(int(op[1]), int(op[2]), int(op[3]), int(op[4]), int(op[5]))
		"m":
			_custom_move(int(op[1]), Vector3(op[2], op[3], op[4]), Vector3(op[5], op[6], op[7]), int(op[8]), int(op[9]), int(op[10]))
		"s":
			mover.shake(int(op[1]), float(op[2]), int(op[3]), int(op[4]), int(op[5]))
		"save":
			camera_saved = true
			saved_state = mover.state()
			_saved_pair = _pair
		"cm":
			if int(op[2]) == 0:
				mcss_mode = int(op[1])
				_reset_mcss()
			else:
				_set_flat(_attacker_slot, int(op[1]) == MCSS_FLAT)
		"sc":
			_scale_code(int(op[1]), float(op[2]), int(op[3]), int(op[4]))
		"w":
			_wait_ticks = int(op[1])
			_wait_camera = true
		"f":
			_wait_ticks = int(op[1])
		"v":
			match int(op[1]):
				VAR_MCSS_SCALED:
					mcss_scaled = int(op[2]) != 0
				VAR_CAMERA_SAVED:
					camera_saved = int(op[2]) != 0
				VAR_CAMERA_LOCKED:
					camera_locked = int(op[2]) != 0
		"if":
			if _compare(_variable(int(op[1])), int(op[2]), int(op[3])):
				_pc = int(op[4])
		"j":
			_pc = int(op[1])
		"cs":
			var track: Dictionary = _moves.get(str(op[1]), {})
			var entries: Array = track.get("entries", [0])
			_ops = track.get("ops", [["e"]])
			_pc = int(entries[0]) if not entries.is_empty() else 0
		"e":
			_pc = _ops.size()


func _preset(move_type: int, preset: int, frames: int, step_wait: int, brake: int) -> void:
	if camera_locked:
		return
	var kind: int = preset
	if kind == TBattleCameraPresets.SAVED_PRESET and not camera_saved:
		kind = TBattleCameraPresets.DEFAULT
	if TBattleCameraPresets.is_reset(kind):
		camera_reset = true
	else:
		_reset_mcss()
	var shot: StringName = TBattleCameraPresets.resolve(kind, _attacker, _defender, _target, per_side > 1, camera_saved)
	if shot == TBattleCameraPresets.NONE:
		return
	if shot == TBattleCameraPresets.FLAT:
		_set_flat_all(true)
		return
	var goal: Vector3 = saved_state if shot == TBattleCameraPresets.SAVED else _shot_goal(shot)
	if shot == TBattleCameraPresets.SAVED and _free_on and _idle_playing:
		goal = _limited(saved_state)
	if shot == TBattleCameraRig.SHOT_WIDE:
		if camera_reset:
			_scale_side(0, WIDE_SCALE_PLAYER, frames, step_wait)
			_scale_side(1, WIDE_SCALE_FOE, frames, step_wait)
			mcss_scaled = true
	elif shot != TBattleCameraPresets.SAVED and mcss_scaled:
		_scale_side(0, 1.0, frames, step_wait)
		_scale_side(1, 1.0, frames, step_wait)
		mcss_scaled = false
	var pair: PackedVector3Array = _saved_pair if shot == TBattleCameraPresets.SAVED else TBattleCameraRig.shot_pos_target(shot)
	_go(shot, goal, move_type, frames, step_wait, brake, pair)


func _custom_move(mode: int, pos: Vector3, target: Vector3, frames: int, step_wait: int, brake: int) -> void:
	_reset_mcss()
	var goal: Vector3 = Vector3.ZERO
	var pair: PackedVector3Array = PackedVector3Array([pos, target])
	if mode == 2:
		var moved: Vector3 = _pan_goal(rig.frame_for(TBattleCameraRig.DEFAULT_POS + pos, TBattleCameraRig.DEFAULT_TARGET + target).to_state(), -1)
		goal = mover.state() + (moved - _rig_default)
		pair = PackedVector3Array([_pair[0] + pos, _pair[1] + target])
	else:
		goal = _pan_goal(rig.frame_for(pos, target).to_state(), -1)
	_go(&"custom", goal, 0 if mode == 0 else 1, frames, step_wait, brake, pair)


## Where a preset's shot takes the camera. With `pixel_perfect` a shot of one Pokémon cannot zoom
## in as B2W2 does, so that Pokémon is put as far from the top of the screen (and from its middle,
## sideways) as B2W2 shows it, counted in the pixels its effects are drawn at: what falls on it
## from the top of B2W2's screen (Thunderbolt) still comes from the top of this one.
func _shot_goal(shot: StringName) -> Vector3:
	var goal: Vector3 = frame(shot).to_state()
	var subject: int = rig.shot_subject(shot)
	if not pixel_perfect or subject < 0 or subject >= rig.markers.size():
		return _pan_goal(goal, subject)
	var view: int = subject if rig.anchors.size() == 2 else subject + TBattleCameraRig.POS_PLAYER_1
	var at: int = _views.find(view)
	if at < 0:
		return _pan_goal(goal, subject)
	var pair: PackedVector3Array = TBattleCameraRig.shot_pos_target(shot)
	var seen: Vector3 = TBattleCameraRig.project(pair[0], pair[1], rig.anchors[subject])
	var unit: float = TBw2Projection.slot_scale(_slots[at], view) / maxf(goal.z, 0.01)
	var spare: float = TBattleCameraRig.STAGE_CENTER.y * 2.0 - TBattleCameraRig.HALF_HEIGHT * 2.0 * unit
	var screen: Vector2 = Vector2(TBattleCameraRig.STAGE_CENTER.x + seen.x * unit, (TBattleCameraRig.HALF_HEIGHT - seen.y) * unit + maxf(spare, 0.0) * close_up_anchor)
	var centre: Vector2 = rig.markers[subject] - (screen - TBattleCameraRig.STAGE_CENTER)
	return Vector3(centre.x, centre.y, goal.z)


## With `pixel_perfect` the stage is never zoomed, so a zoomed frame's focus would leave its
## subject (the anchor `subject`, or the middle of them all) nearer the centre than B2W2 shows it:
## the pan that puts the subject on the same point of the screen without the zoom.
func _pan_goal(goal: Vector3, subject: int) -> Vector3:
	if not pixel_perfect or rig == null or rig.markers.is_empty() or is_equal_approx(goal.z, 1.0):
		return goal
	var pivot: Vector2 = Vector2.ZERO
	if subject >= 0 and subject < rig.markers.size():
		pivot = rig.markers[subject]
	else:
		for marker: Vector2 in rig.markers:
			pivot += marker
		pivot /= float(rig.markers.size())
	var centre: Vector2 = pivot - (pivot - Vector2(goal.x, goal.y)) * goal.z
	return Vector3(centre.x, centre.y, goal.z)


func _go(shot: StringName, goal: Vector3, move_type: int, frames: int, step_wait: int, brake: int, pair: PackedVector3Array) -> void:
	var moving: bool = not goal.is_equal_approx(mover.goal() if mover.is_moving() else mover.state())
	if move_type == 0:
		mover.cut(goal)
	elif _free_on and _idle_playing:
		mover.glide_to(goal, b2w2_ticks(frames, step_wait, brake))
	else:
		mover.move_to(goal, frames, step_wait, brake)
	_aim(pair, 0 if move_type == 0 else b2w2_ticks(frames, step_wait, brake))
	if moving:
		shot_started.emit(shot)


## Whether B2W2's camera at `pair` (position, target) has the anchor `index` of the rig on screen,
## counting how far its sprite reaches at that depth.
func in_view(pair: PackedVector3Array, index: int) -> bool:
	if rig == null or index < 0 or index >= rig.anchors.size():
		return true
	var seen: Vector3 = TBattleCameraRig.project(pair[0], pair[1], rig.anchors[index])
	if seen.z <= 0.5:
		return false
	var reach: float = OUT_OF_VIEW_MARGIN * TBattleCameraRig.project(TBattleCameraRig.DEFAULT_POS, TBattleCameraRig.DEFAULT_TARGET, rig.anchors[index]).z / seen.z
	return absf(seen.x) <= DS_HALF_WIDTH + reach and absf(seen.y) <= TBattleCameraRig.HALF_HEIGHT + reach


## The camera goes to `pair`: each Pokémon B2W2 would not see there fades out over `ticks` (at once
## with 0), the others back in. The idle wanders hide nobody: Tessera shows them over the menus,
## held in the menu framing, where the player's Pokémon stays in view (a Tessera choice).
func _aim(pair: PackedVector3Array, ticks: int) -> void:
	_pair = pair
	for i: int in _slots.size():
		var view: int = _views[i]
		var index: int = view if per_side == 1 else view - TBattleCameraRig.POS_PLAYER_1
		var goal: float = 1.0 if not hide_out_of_view or _idle_playing or in_view(pair, index) else 0.0
		if ticks <= 0:
			_seen[i] = goal
			_seen_step[i] = 0.0
		else:
			_seen_step[i] = (goal - _seen[i]) / float(ticks)
	_apply_seen()


func _tick_seen() -> void:
	for i: int in _seen.size():
		if _seen_step[i] == 0.0:
			continue
		_seen[i] = clampf(_seen[i] + _seen_step[i], 0.0, 1.0)
		if _seen[i] <= 0.0 or _seen[i] >= 1.0:
			_seen_step[i] = 0.0
		_show_seen(i)


## Only the slots whose fade changes are written: effects that fade a slot themselves (the rooms)
## keep their own value while the camera stands still.
func _apply_seen() -> void:
	for i: int in _slots.size():
		_show_seen(i)


func _show_seen(index: int) -> void:
	var slot: TBattleSlot = _slots[index]
	if is_instance_valid(slot) and not is_equal_approx(slot.modulate.a, _seen[index]):
		slot.modulate.a = _seen[index]


func _variable(id: int) -> int:
	match id:
		VAR_ATTACKER_VANISH:
			return 1 if _attacker_slot != null and _attacker_slot.sprite != null and not _attacker_slot.sprite.visible else 0
		VAR_ATTACKER_SIDE:
			return _attacker & 1 if _attacker != TBattleCameraRig.POS_NONE else 0
		VAR_BATTLE_STYLE:
			return 0 if per_side <= 1 else 1
		VAR_MCSS_SCALED:
			return 1 if mcss_scaled else 0
		VAR_CAMERA_SAVED:
			return 1 if camera_saved else 0
		VAR_CAMERA_LOCKED:
			return 1 if camera_locked else 0
	return 0


static func _compare(value: int, cmp: int, constant: int) -> bool:
	match cmp:
		0:
			return value == constant
		1:
			return value != constant
		2:
			return value < constant
		3:
			return value > constant
		4:
			return value <= constant
		5:
			return value >= constant
	return false


func _reset_mcss() -> void:
	_set_flat_all(mcss_mode != MCSS_DEPTH)


func _set_flat_all(on: bool) -> void:
	for i: int in _flat.size():
		_flat[i] = on


func _set_flat(slot: TBattleSlot, on: bool) -> void:
	var at: int = _slots.find(slot)
	if at >= 0:
		_flat[at] = on


## `McssScale` of the whole field (`code` 0), the player's side (1) or the foe's (2).
func _scale_code(code: int, value: float, frames: int, step_wait: int) -> void:
	if code == 0 or code == 1:
		_scale_side(0, value, frames, step_wait)
	if code == 0 or code == 2:
		_scale_side(1, value, frames, step_wait)


func _scale_side(side: int, value: float, frames: int, step_wait: int) -> void:
	_side_goal[side] = value
	_side_step[side] = (value - _side_scale[side]) / float(maxi(frames, 1))
	_scale_wait[side] = step_wait
	_scale_wait_reset[side] = step_wait


## Ticks a B2W2 move lasts: `2 * frames - brake + 1` steps with a brake, `frames` without, one step
## every `wait + 1` ticks.
static func b2w2_ticks(frames: int, step_wait: int, brake: int) -> int:
	var count: int = maxi(frames, 1)
	var steps: int = 2 * count - brake + 1 if brake > 0 and brake <= count else count
	return steps * (step_wait + 1)


## The camera state `value` as shown: inside the menu framing while a menu is open (see
## `menu_zoom_in`), except while a wander sweeps freely or eases back from one.
func _shown(value: Vector3) -> Vector3:
	if not _idle_on or menu_zoom_in:
		return value
	var held: Vector3 = _limited(value)
	var free: float = 0.0
	if _free_on:
		free = 1.0
	elif _free_left > 0 and wander_release > 0:
		var t: float = float(_free_left) / float(wander_release)
		free = t * t * (3.0 - 2.0 * t)
	return held.lerp(value, free)


## The menu framing of `value`: no zoom in, the stage not raised, no sideways pan in doubles.
func _limited(value: Vector3) -> Vector3:
	var held: Vector3 = Vector3(value.x, TBattleCameraRig.STAGE_CENTER.y, minf(value.z, 1.0))
	if per_side > 1:
		held.x = TBattleCameraRig.STAGE_CENTER.x
	return held


func _tick_scales() -> void:
	for s: int in 2:
		if _side_scale[s] == _side_goal[s]:
			continue
		if _scale_wait[s] > 0:
			_scale_wait[s] -= 1
			continue
		_scale_wait[s] = _scale_wait_reset[s]
		_side_scale[s] += _side_step[s]
		if (_side_step[s] >= 0.0 and _side_scale[s] >= _side_goal[s] - 0.000001) or (_side_step[s] < 0.0 and _side_scale[s] <= _side_goal[s] + 0.000001):
			_side_scale[s] = _side_goal[s]


func _finish_scales() -> void:
	for s: int in 2:
		_side_scale[s] = _side_goal[s]


func _apply() -> void:
	if stage == null:
		return
	var value: Vector3 = mover.state()
	value = _shown(value)
	var zoom: float = 1.0 if pixel_perfect else maxf(value.z, 0.01)
	var shake: Vector2 = _shake_x * mover.shake_offset.x + _shake_y * mover.shake_offset.y
	var screen: Vector2 = TBattleCameraRig.STAGE_CENTER * 2.0
	if bounds.has_area() and not pixel_perfect:
		zoom = maxf(zoom, maxf(screen.x / bounds.size.x, screen.y / bounds.size.y))
	var at: Vector2 = TBattleCameraRig.STAGE_CENTER - Vector2(value.x, value.y) * zoom - shake
	if bounds.has_area():
		at.x = clampf(at.x, screen.x - bounds.end.x * zoom, -bounds.position.x * zoom)
		at.y = clampf(at.y, screen.y - bounds.end.y * zoom, -bounds.position.y * zoom)
	stage.scale = Vector2(zoom, zoom)
	stage.position = at
	for i: int in _slots.size():
		var slot: TBattleSlot = _slots[i]
		var side_scale: float = _side_scale[0] if slot.near else _side_scale[1]
		var size: float = side_scale / zoom if _flat[i] else side_scale
		slot.scale = Vector2.ONE if pixel_perfect else Vector2(size, size)
