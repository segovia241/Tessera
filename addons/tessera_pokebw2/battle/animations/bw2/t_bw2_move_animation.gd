class_name TBw2MoveAnimation
extends TBattleMoveAnimation
## A move animation of Black 2 / White 2, imported from the decompilation's effect scripts
## (`../pokebw2/res/battle/animations/moves/*.s`, run by `btlv_effvm.c`) by
## `tools/pokebw2/import_move_animations.py bw2`.
##
## Each animation of the `AnimationPlayer` (`variant_0`, `variant_1`... one per script variant) is
## made of method keys on this node, one per command of the script, at the time the game runs it
## (60 steps per second). The methods below are those commands:
##   camera_preset, camera_move, camera_shake      the battle camera (`TBattleCamera`)
##   stage_fade, mon_fade                          the stage or Pokémon fade towards a colour
##   bg_load, bg_move, bg_wave, set_vanish         the effect's own background (the DS's BG 3) is
##                                                 loaded, scrolls or waves; the platforms (0),
##                                                 the field (1) or that background (2) hide
##   mon_move, mon_scale, mon_rotate, mon_alpha    a Pokémon moves, stretches, turns or fades
##   mon_pause                                     its own animation stops or goes on
##   emit, emit_ortho, emit_at, emit_moving        SPL particles (`TSplEmitter`), particle_delete
##   sound, sound_slide, sound_pan, sound_stop     a sound and its pitch or volume sliding
##   wait_for                                      waits until the camera, the Pokémon, the
##                                                 particles and the fades are done (`kind` 0), or
##                                                 only some (B2W2's `EFFVM_WAIT_*`)
##   end                                           the animation is over
## How long a `wait_for` lasts is not in the timeline: the key waits for what is really on screen
## and playback then goes on from the next key, so keys can be moved, added and removed freely.
## Other tracks of the animation (of nodes added to the scene) are played along.
##
## Pokémon are named `&"attacker"`, `&"defender"`, `&"attacker_partner"`, `&"defender_partner"`,
## `&"all"`, `&"player_side"`, `&"enemy_side"` or by their B2W2 place (0 and 1 in a single battle,
## 2 to 5 in a double one). Distances are B2W2 world units (a Pokémon is about 6 tall).
@warning_ignore_start("integer_division")

const STEP: float = 1.0 / 60.0
const PARTICLES_DIR: String = "res://addons/tessera_pokebw2/battle/scene/effects/bw2/particles"
const VANISH_SHOW: int = 0
const VANISH_HIDE: int = 1
const VANISH_TOGGLE: int = 2
const VANISH_SAVE_HIDE: int = 3
const VANISH_RESTORE: int = 4
const VANISH_RESTORE_ALL: int = 5
const WAIT_ALL: int = 0
const WAIT_CAMERA: int = 1
const WAIT_PARTICLES: int = 2
const WAIT_MCSS: int = 3
## A wait gives up after this many steps (an emitter that never ends, a key that was removed).
const WAIT_LIMIT: int = 900
const MOVE_JUMP: int = 0
const MOVE_STEP: int = 1
const MOVE_SWING: int = 2
const MOVE_SHAKE: int = 3
const MOVE_RETURN: int = 5
const MOVE_RESET: int = 6
const KIND_POSITION: int = 0
const KIND_SCALE: int = 1
const KIND_ROTATION: int = 2
const KIND_ALPHA: int = 3
const SLIDE_PITCH: int = 0
const SLIDE_VOLUME: int = 1
## The steps in a second of DS pitch: 64 to a semitone.
const VANISH_STAGE: int = 0
const VANISH_FIELD: int = 1
const VANISH_BG: int = 2
const WAVE_FADE_IN: int = 1
const WAVE_FADE_OUT: int = 2
const WAVE_FADE_IN_OUT: int = 3
## Stage pixels per pixel of an effect background: the size the foe's side is drawn at.
const BG_SCALE: float = 2.0
## Pixels of the background drawn past each edge of the screen: the camera moves the stage after
## the background is placed.
const BG_MARGIN: float = 32.0
## Rows of an effect background the DS shows (its screen's height); the rest of the 256-row map is
## unused, so only these repeat when the view is taller than the DS's.
const BG_ROWS: int = 192
const BG_WAVE: Shader = preload("res://addons/tessera_pokebw2/battle/animations/bw2/bw2_bg_wave.gdshader")
const PITCH_OCTAVE: float = 768.0


class Call:
	var time: float = 0.0
	var order: int = 0
	var method: StringName = &""
	var args: Array = []


class Fade:
	var slots: Array[TBattleSlot] = []
	var active: bool = true
	var evy: int = 0
	var goal: int = 0
	var wait: int = 0
	var wait_reset: int = 0
	var color: Color = Color.BLACK


## `BtlvEffToolMove`: a value going to its end by a step every `wait_reset` + 1 steps, or swinging.
class Glide:
	var slot: TBattleSlot = null
	var kind: int = 0
	var type: int = 0
	var value: Vector2 = Vector2.ZERO
	var start: Vector2 = Vector2.ZERO
	var goal: Vector2 = Vector2.ZERO
	var step: Vector2 = Vector2.ZERO
	var step_time: int = 0
	var step_time_reset: int = 0
	var wait: int = 0
	var wait_reset: int = 0
	var count: int = 0


## `BtlvEffvmEmitterMotionWork`: an emitter going from one place to another along an arc.
class Motion:
	var emitter: TSplEmitter = null
	var type: int = 0
	var frames: int = 0
	var angle: float = 0.0
	var angle_step: float = 0.0
	var turn: float = 0.0
	var turn_step: float = 0.0
	var radius: float = 0.0
	var height: float = 0.0
	var origin: Vector3 = Vector3.ZERO
	var basis: Basis = Basis.IDENTITY


## `BtlvEffvmSeMoveWork`: a sound's pitch or volume sliding.
class Slide:
	var player: int = 0
	var type: int = 0
	var param: int = 0
	var start: int = 0
	var goal: int = 0
	var value: float = 0.0
	var step: float = 0.0
	var frames: int = 0
	var frames_reset: int = 0
	var wait: int = 0
	var wait_reset: int = 0
	var count: int = 0


var _space: Node2D = null
var _player: AnimationPlayer = null
var _animation: StringName = &""
var _keys: Array[Call] = []
var _next: int = 0
var _clock: float = 0.0
var _acc: float = 0.0
var _running: bool = false
var _synced: bool = false
var _waiting: int = -1
var _waited: int = 0
var _emitters: Array[TSplEmitter] = []
var _motions: Array[Motion] = []
var _mon_fades: Array[Fade] = []
var _stage: Fade = null
var _stage_amount: float = 0.0
var _stage_color: Color = Color.BLACK
var _fade_layer: Node2D = null
var _tweens: Array[Glide] = []
var _offsets: Dictionary[TBattleSlot, Vector2] = {}
var _scales: Dictionary[TBattleSlot, Vector2] = {}
var _paused: Dictionary[TBattleSlot, bool] = {}
var _touched: Dictionary[TBattleSlot, bool] = {}
var _sounds: Dictionary[int, Variant] = {}
var _sound_pitch: Dictionary[int, int] = {}
var _slides: Array[Slide] = []
var _delayed: Array[Call] = []
var _notes: PackedStringArray = PackedStringArray()
var _bg: Sprite2D = null
var _bg_shown: bool = false
var _bg_offset: Vector2 = Vector2.ZERO
var _bg_step: Vector2 = Vector2.ZERO
var _bg_steps: int = 0
var _bg_wait: int = 0
var _bg_wait_reset: int = 0
var _wave_frames: int = 0
var _wave_count: int = 0
var _wave_amplitude: float = 0.0
var _wave_fade: int = 0
var _wave_fade_frames: int = 0
var _hidden: Array[CanvasItem] = []


func _ready() -> void:
	set_process(false)


func _start(variant: int) -> void:
	_space = get_parent() as Node2D
	_player = animation_player()
	if _space == null or _player == null or user == null:
		_end()
		return
	var names: PackedStringArray = _player.get_animation_list()
	if names.is_empty():
		_end()
		return
	var wanted: String = "variant_%d" % variant
	_animation = StringName(wanted) if names.has(wanted) else StringName(names[0])
	_read_keys(_player.get_animation(_animation))
	_follow_other_tracks(_player.get_animation(_animation))
	_fade_layer = Node2D.new()
	_fade_layer.name = &"MoveFade"
	_space.add_child(_fade_layer)
	_space.move_child(_fade_layer, _first_slot_index())
	_fade_layer.draw.connect(_draw_fade)
	if camera != null:
		camera.begin_script(user, target, move_id)
	_running = true
	_dispatch()
	set_process(_running)


## The method keys of this node's tracks, in time order (tracks in their own order at one time: a
## track holds one key at a time, so commands of the same step are on several tracks).
func _read_keys(animation: Animation) -> void:
	_keys.clear()
	if animation == null:
		return
	for track: int in animation.get_track_count():
		if animation.track_get_type(track) != Animation.TYPE_METHOD or not animation.track_is_enabled(track):
			continue
		if _player.get_node_or_null(_player.root_node).get_node_or_null(animation.track_get_path(track)) != self:
			continue
		for index: int in animation.track_get_key_count(track):
			var key: Call = Call.new()
			key.time = animation.track_get_key_time(track, index)
			key.method = animation.method_track_get_name(track, index)
			key.args = animation.method_track_get_params(track, index)
			key.order = _keys.size()
			_keys.append(key)
	_keys.sort_custom(func(a: Call, b: Call) -> bool: return a.time < b.time if a.time != b.time else a.order < b.order)


## Tracks that are not this node's method keys (nodes added to the scene by hand) are played along
## by the AnimationPlayer, on a copy of the animation without those keys: this node runs them.
func _follow_other_tracks(animation: Animation) -> void:
	_synced = false
	if animation == null:
		return
	var copy: Animation = animation.duplicate() as Animation
	var others: int = 0
	for track: int in copy.get_track_count():
		if copy.track_get_type(track) == Animation.TYPE_METHOD and _player.get_node_or_null(_player.root_node).get_node_or_null(copy.track_get_path(track)) == self:
			copy.track_set_enabled(track, false)
		elif copy.track_is_enabled(track):
			others += 1
	if others == 0:
		return
	var library: AnimationLibrary = AnimationLibrary.new()
	library.add_animation(&"play", copy)
	_player.add_animation_library(&"_run", library)
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_player.play(&"_run/play")
	_player.pause()
	_synced = true


func _process(delta: float) -> void:
	if not _running:
		return
	_acc += delta * speed
	var steps: int = 0
	while _acc >= STEP and steps < 8 and _running:
		_acc -= STEP
		steps += 1
		_tick()


## One step of the DS: what is going on advances, then the script goes on if it is not waiting.
func _tick() -> void:
	_step_fades()
	_step_background()
	_step_tweens()
	_step_motions()
	_step_delayed()
	_step_slides()
	var alive: Array[TSplEmitter] = []
	for emitter: TSplEmitter in _emitters:
		if is_instance_valid(emitter) and not emitter.is_done():
			alive.append(emitter)
	_emitters = alive
	if _waiting >= 0:
		_waited += 1
		if not _idle(_waiting) and _waited < WAIT_LIMIT:
			return
		if (_waiting == WAIT_ALL or _waiting == WAIT_CAMERA) and camera != null:
			camera.script_stopped()
		_waiting = -1
		if _next < _keys.size():
			_clock = maxf(_clock, _keys[_next].time)
	else:
		_clock += STEP
	_dispatch()


func _dispatch() -> void:
	while _running and _waiting < 0 and _next < _keys.size() and _keys[_next].time <= _clock + STEP * 0.25:
		var key: Call = _keys[_next]
		_next += 1
		if has_method(key.method):
			callv(key.method, key.args)
	if _running and _waiting < 0 and _next >= _keys.size():
		end()
		return
	if _running and _synced:
		_player.seek(minf(_clock, _player.current_animation_length), true)


func _idle(kind: int) -> bool:
	if kind == WAIT_ALL or kind == WAIT_CAMERA:
		if camera != null and camera.is_moving():
			return false
	if kind == WAIT_ALL or kind == WAIT_MCSS:
		if not _tweens.is_empty():
			return false
		for fade: Fade in _mon_fades:
			if fade.active:
				return false
	if kind == WAIT_ALL or kind == WAIT_PARTICLES:
		for emitter: TSplEmitter in _emitters:
			if not emitter.is_endless():
				return false
	if kind == WAIT_ALL or (kind >= 6 and kind <= 9):
		if _stage != null and _stage.active:
			return false
	if kind >= 10 and kind <= 15:
		if not _slides.is_empty() or not _delayed.is_empty():
			return false
		for index: int in _sounds:
			if _sound_of(index) != null and _sound_of(index).playing:
				return false
	return true


func _first_slot_index() -> int:
	for child: Node in _space.get_children():
		if child is TBattleSlot:
			return child.get_index()
	return 0


func _exit_tree() -> void:
	_restore()


## Leaves the Pokémon and the stage as they were.
func _restore() -> void:
	for slot: TBattleSlot in _touched:
		if not is_instance_valid(slot) or slot.sprite == null:
			continue
		TBattleMechanicEffect.apply_silhouette(slot.sprite, 0.0, Color.BLACK)
		slot.sprite.position = slot.rest_position
		slot.sprite.scale = slot.full_scale()
		slot.sprite.rotation = 0.0
		slot.sprite.modulate = slot.body_tint
		var animated: TAnimatedSpeciesSprite = slot.sprite as TAnimatedSpeciesSprite
		if animated != null:
			animated.sunk = 0.0
		if animated != null and _paused.get(slot, false):
			animated.playing = true
	_touched.clear()
	_paused.clear()
	_tweens.clear()
	_mon_fades.clear()
	if _fade_layer != null and is_instance_valid(_fade_layer) and not _fade_layer.is_queued_for_deletion():
		_fade_layer.queue_free()
	_fade_layer = null
	for item: CanvasItem in _hidden:
		if is_instance_valid(item):
			item.visible = true
	_hidden.clear()
	if _bg != null and is_instance_valid(_bg) and not _bg.is_queued_for_deletion():
		_bg.queue_free()
	_bg = null
	_bg_shown = false
	_bg_steps = 0
	_wave_frames = 0


## What a script names: a place or one of the names above.
func slots_of(who: Variant) -> Array[TBattleSlot]:
	var found: Array[TBattleSlot] = []
	if who is int:
		var place: int = who
		for child: Node in _space.get_children():
			var slot: TBattleSlot = child as TBattleSlot
			if slot != null and place_of(slot) == place:
				found.append(slot)
		return found
	match str(who):
		"attacker":
			found.append(user)
		"defender":
			found.append(target)
		"attacker_partner", "defender_partner":
			var of: TBattleSlot = user if str(who) == "attacker_partner" else target
			for child: Node in _space.get_children():
				var slot: TBattleSlot = child as TBattleSlot
				if slot != null and slot != of and slot.near == of.near:
					found.append(slot)
		"all", "player_side", "enemy_side":
			for child: Node in _space.get_children():
				var slot: TBattleSlot = child as TBattleSlot
				if slot != null and (str(who) == "all" or slot.near == (str(who) == "player_side")):
					found.append(slot)
	return found


func _first_of(who: Variant) -> TBattleSlot:
	var found: Array[TBattleSlot] = slots_of(who)
	return found[0] if not found.is_empty() else null


## B2W2's place of a slot (`btlv_mcss.c`: 0 and 1 in a single battle, 2 to 5 in a double one; even
## the player's, odd the foe's).
func place_of(slot: TBattleSlot) -> int:
	var same_side: int = 0
	for child: Node in _space.get_children():
		var other: TBattleSlot = child as TBattleSlot
		if other != null and other.near == slot.near:
			same_side += 1
	var side: int = 0 if slot.near else 1
	return side if same_side < 2 else 2 + slot.index * 2 + side


# --- Flow ---------------------------------------------------------------------------------------

func wait_for(kind: int) -> void:
	_waiting = kind
	_waited = 0


func end() -> void:
	if not _running:
		return
	_running = false
	set_process(false)
	for emitter: TSplEmitter in _emitters:
		if is_instance_valid(emitter):
			emitter.queue_free()
	_emitters.clear()
	_motions.clear()
	_slides.clear()
	_delayed.clear()
	_restore()
	_end()


## A command of the script that is not played yet: kept in the timeline so nothing is lost.
func note(text: String) -> void:
	_notes.append(text)


func notes() -> PackedStringArray:
	return _notes


# --- Camera -------------------------------------------------------------------------------------

func camera_preset(move_type: int, preset: int, frames: int, wait: int, brake: int) -> void:
	if camera != null:
		camera.script_op(["p", move_type, preset, frames, wait, brake])


func camera_move(mode: int, pos: Vector3, aim_at: Vector3, frames: int, wait: int, brake: int) -> void:
	if camera != null:
		camera.script_op(["m", mode, pos.x, pos.y, pos.z, aim_at.x, aim_at.y, aim_at.z, frames, wait, brake])


func camera_shake(dir: int, amplitude: float, frames: int, wait: int, count: int) -> void:
	if camera != null:
		camera.script_op(["s", dir, amplitude, frames, wait, count])


# --- Fades --------------------------------------------------------------------------------------

## The stage fades towards `color`: `from` and `to` out of 16, one step every `wait` + 1.
func stage_fade(_what: int, from: int, to: int, wait: int, color: Color) -> void:
	_stage = Fade.new()
	_stage.evy = from
	_stage.goal = to
	_stage.wait_reset = wait
	_stage.color = color


func mon_fade(who: Variant, from: int, to: int, wait: int, color: Color) -> void:
	var fade: Fade = Fade.new()
	fade.slots = slots_of(who)
	fade.evy = from
	fade.goal = to
	fade.wait_reset = wait
	fade.color = color
	for slot: TBattleSlot in fade.slots:
		_touched[slot] = true
	_mon_fades.append(fade)


func _step_fade(fade: Fade) -> bool:
	if not fade.active:
		return false
	if fade.wait != 0:
		fade.wait -= 1
		return false
	fade.wait = fade.wait_reset
	return true


func _step_fades() -> void:
	if _stage != null and _step_fade(_stage):
		_stage_amount = clampf(_stage.evy / 16.0, 0.0, 1.0)
		_stage_color = _stage.color
		if _fade_layer != null and is_instance_valid(_fade_layer):
			_fade_layer.queue_redraw()
		_advance_fade(_stage)
	var kept: Array[Fade] = []
	for fade: Fade in _mon_fades:
		if _step_fade(fade):
			for slot: TBattleSlot in fade.slots:
				if is_instance_valid(slot) and slot.sprite != null:
					TBattleMechanicEffect.apply_silhouette(slot.sprite, clampf(fade.evy / 16.0, 0.0, 1.0), fade.color)
			_advance_fade(fade)
		if fade.active:
			kept.append(fade)
	_mon_fades = kept


func _advance_fade(fade: Fade) -> void:
	if fade.evy == fade.goal:
		fade.active = false
	elif fade.evy > fade.goal:
		fade.evy -= 1
	else:
		fade.evy += 1


func stage_fade_color() -> Color:
	return Color(_stage_color.r, _stage_color.g, _stage_color.b, _stage_amount)


func _draw_fade() -> void:
	if _stage_amount > 0.0:
		_fade_layer.draw_rect(Rect2(-4000.0, -4000.0, 8000.0, 8000.0), stage_fade_color())


# --- Background ---------------------------------------------------------------------------------

## `LoadBg`: the effect's background, a picture that repeats and stays on the screen whatever the
## camera does. It is seen once `set_vanish` shows it, behind the platforms and the Pokémon.
func bg_load(texture: Texture2D) -> void:
	if _bg == null:
		_bg = Sprite2D.new()
		_bg.name = &"MoveBackground"
		_bg.centered = false
		_bg.region_enabled = true
		_bg.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_bg.scale = Vector2(BG_SCALE, BG_SCALE)
		_space.add_child(_bg)
		_space.move_child(_bg, 0)
	_bg.texture = _shown_rows(texture)
	_bg.material = null
	_bg_offset = Vector2.ZERO
	_bg_steps = 0
	_wave_frames = 0
	_place_background()


## `BgMove`: `mode` 0 puts the background on (`x`, `y`), 1 takes it that much further over `frames`
## steps (one every `wait` + 1) and 4 moves it that much every step for `frames` steps, the other
## way when the foe attacks.
func bg_move(mode: int, x: int, y: int, frames: int, wait: int) -> void:
	_bg_wait = 0
	_bg_wait_reset = 0
	match mode:
		MOVE_JUMP:
			_bg_offset = Vector2(x, y)
			_bg_steps = 0
		MOVE_STEP:
			_bg_step = Vector2(x, y) / float(maxi(frames, 1))
			_bg_steps = maxi(frames, 1)
			_bg_wait_reset = wait
		_:
			_bg_step = Vector2(-x if place_of(user) % 2 == 1 else x, y)
			_bg_steps = frames + 1


## `BgWave`: the background's lines shift sideways (`mode` 0) or up and down (1) as a wave of
## `amplitude` pixels that turns `step` degrees per line and runs down a line per step, for
## `frames` steps. `fade` 1 grows it over `fade_frames`, 2 dies it down, 3 both.
func bg_wave(mode: int, amplitude: float, step: int, frames: int, fade: int, fade_frames: int) -> void:
	if _bg == null:
		return
	var wave: ShaderMaterial = ShaderMaterial.new()
	wave.shader = BG_WAVE
	wave.set_shader_parameter(&"vertical", mode == 1)
	wave.set_shader_parameter(&"degrees_per_line", float(step))
	_bg.material = wave
	_wave_amplitude = amplitude
	_wave_frames = frames
	_wave_count = 0
	_wave_fade = fade
	_wave_fade_frames = maxi(fade_frames, 1)


## `SetVanish`: hides or shows the platforms (`what` 0), the field behind them (1) or the
## effect's background (2).
func set_vanish(what: int, gone: bool) -> void:
	match what:
		VANISH_STAGE:
			for child: Node in _space.get_children():
				if child is Sprite2D and child != _bg:
					_set_hidden(child as CanvasItem, gone)
		VANISH_FIELD:
			if _space.get_parent() != null:
				for child: Node in _space.get_parent().get_children():
					if child is Sprite2D or child is TBattleBackdrop:
						_set_hidden(child as CanvasItem, gone)
		VANISH_BG:
			_bg_shown = not gone
			_place_background()


func background_visible() -> bool:
	return _bg != null and _bg.visible


func background_offset() -> Vector2:
	return _bg_offset


func _set_hidden(item: CanvasItem, gone: bool) -> void:
	if gone and item.visible:
		item.visible = false
		_hidden.append(item)
	elif not gone and _hidden.has(item):
		item.visible = true
		_hidden.erase(item)


func _step_background() -> void:
	if _bg == null:
		return
	if _bg_steps > 0:
		if _bg_wait > 0:
			_bg_wait -= 1
		else:
			_bg_wait = _bg_wait_reset
			_bg_offset += _bg_step
			_bg_steps -= 1
	if _wave_frames > 0:
		var wave: ShaderMaterial = _bg.material as ShaderMaterial
		var amplitude: float = _wave_amplitude
		if (_wave_fade == WAVE_FADE_IN or _wave_fade == WAVE_FADE_IN_OUT) and _wave_count < _wave_fade_frames:
			amplitude *= float(_wave_count) / float(_wave_fade_frames)
		elif (_wave_fade == WAVE_FADE_OUT or _wave_fade == WAVE_FADE_IN_OUT) and _wave_count > _wave_frames - _wave_fade_frames:
			amplitude *= float(_wave_frames - _wave_count) / float(_wave_fade_frames)
		_wave_count += 1
		if wave != null:
			wave.set_shader_parameter(&"amplitude", amplitude)
			wave.set_shader_parameter(&"shift", float(_wave_count))
			wave.set_shader_parameter(&"offset_y", floorf(_bg_offset.y))
		if _wave_count >= _wave_frames:
			_wave_frames = 0
			_bg.material = null
	_place_background()


## Keeps the background on the screen: the stage it is drawn in moves with the camera.
## Covers the whole screen as the stage is now (the camera moves and scales the stage the
## background is drawn in), with `BG_MARGIN` to spare for the camera's next step.
func _place_background() -> void:
	if _bg == null:
		return
	_bg.visible = _bg_shown
	var view: Vector2 = get_viewport_rect().size
	var parent: Node2D = _bg.get_parent() as Node2D
	var into_stage: Transform2D = parent.get_global_transform_with_canvas().affine_inverse() if parent != null else Transform2D.IDENTITY
	var corner: Vector2 = into_stage * Vector2.ZERO
	var size: Vector2 = (into_stage * view) - corner
	var margin: Vector2 = Vector2(BG_MARGIN, BG_MARGIN)
	_bg.position = corner - margin * BG_SCALE
	_bg.region_rect = Rect2(_bg_offset.floor() - margin, (size / BG_SCALE).ceil() + margin * 2.0)


static var _cropped: Dictionary[Texture2D, Texture2D] = {}


## `texture` with only the rows the DS shows, so repeating it never brings in the unused ones.
static func _shown_rows(texture: Texture2D) -> Texture2D:
	if texture == null or texture.get_height() <= BG_ROWS:
		return texture
	if not _cropped.has(texture):
		var image: Image = texture.get_image()
		if image == null:
			return texture
		if image.is_compressed():
			image.decompress()
		_cropped[texture] = ImageTexture.create_from_image(image.get_region(Rect2i(0, 0, image.get_width(), BG_ROWS)))
	return _cropped[texture]


# --- Pokémon ------------------------------------------------------------------------------------

## `McssMoveXY`: `type` 1 goes `by` further over `frames` steps, 2 swings there and back `times`
## times (3 the same, turning every other time), 0 jumps, 5 walks back and 6 jumps back to its
## place. One step every `wait` + 1; the foe's side moves mirrored.
func mon_move(who: Variant, type: int, by: Vector2, frames: int, wait: int, times: int) -> void:
	for slot: TBattleSlot in slots_of(who):
		var offset: Vector2 = Vector2(-by.x if place_of(slot) % 2 == 1 else by.x, by.y)
		var from: Vector2 = _offsets.get(slot, Vector2.ZERO)
		match type:
			MOVE_RESET:
				_set_value(slot, KIND_POSITION, Vector2.ZERO)
			MOVE_JUMP:
				_set_value(slot, KIND_POSITION, offset)
			MOVE_RETURN:
				_tween(slot, KIND_POSITION, MOVE_STEP, from, Vector2.ZERO, frames, wait, times)
			MOVE_STEP:
				_tween(slot, KIND_POSITION, MOVE_STEP, from, from + offset, frames, wait, times)
			_:
				_tween(slot, KIND_POSITION, type, from, offset, frames, wait, times)


## `McssScale`: as `mon_move`, on the Pokémon's size (1 is its own).
func mon_scale(who: Variant, type: int, to: Vector2, frames: int, wait: int, times: int) -> void:
	for slot: TBattleSlot in slots_of(who):
		var from: Vector2 = _scales.get(slot, Vector2.ONE)
		match type:
			MOVE_JUMP:
				_set_value(slot, KIND_SCALE, to)
			MOVE_RETURN, MOVE_RESET:
				_tween(slot, KIND_SCALE, MOVE_STEP, from, Vector2.ONE, frames, wait, times)
			_:
				_tween(slot, KIND_SCALE, type, from, to, frames, wait, times)


func mon_rotate(who: Variant, type: int, degrees: float, frames: int, wait: int, times: int) -> void:
	for slot: TBattleSlot in slots_of(who):
		var from: Vector2 = Vector2(rad_to_deg(slot.sprite.rotation), 0.0) if slot.sprite != null else Vector2.ZERO
		if type == MOVE_JUMP:
			_set_value(slot, KIND_ROTATION, Vector2(degrees, 0.0))
		else:
			_tween(slot, KIND_ROTATION, type, from, Vector2(degrees, 0.0), frames, wait, times)


func mon_alpha(who: Variant, type: int, alpha: float, frames: int, wait: int, times: int) -> void:
	for slot: TBattleSlot in slots_of(who):
		var from: Vector2 = Vector2(slot.sprite.modulate.a, 0.0) if slot.sprite != null else Vector2.ONE
		if type == MOVE_JUMP:
			_set_value(slot, KIND_ALPHA, Vector2(alpha, 0.0))
		else:
			_tween(slot, KIND_ALPHA, type, from, Vector2(alpha, 0.0), frames, wait, times)


## `McssSetMode` (`BtlvMcss_SetVanish`): the Pokémon is shown (0) or hidden (1) at once, with no
## animation of its own; 2 turns it around; 3 hides it remembering that it already was, and 4 brings
## back what 3 hid (`BTLV_MCSS_VANISH_SAVE_HIDE`, `_RESTORE`); 5 shows every Pokémon
## (`BtlvMcss_RestoreVanish`). What a script leaves hidden stays so after the animation, as in
## B2W2 (Fly's first turn): the presenter shows it when it strikes, cannot move, faints or leaves.
func mon_vanish(who: Variant, mode: int) -> void:
	if mode == VANISH_RESTORE_ALL:
		for slot: TBattleSlot in slots_of(&"all"):
			slot.set_gone(false)
		return
	for slot: TBattleSlot in slots_of(who):
		match mode:
			VANISH_SHOW:
				slot.set_gone(false)
			VANISH_HIDE:
				slot.set_gone(true)
			VANISH_TOGGLE:
				slot.set_gone(not slot.gone)
			VANISH_SAVE_HIDE:
				var already: bool = slot.gone
				slot.set_gone(true)
				slot.gone_kept = already
			VANISH_RESTORE:
				if slot.gone_kept:
					slot.gone_kept = false
				else:
					slot.set_gone(false)


## `McssSetValue` (`BtlvMcss_SetShadowVanish`): the Pokémon's shadow is hidden or shown, alone.
func shadow_vanish(who: Variant, gone: bool) -> void:
	for slot: TBattleSlot in slots_of(who):
		slot.set_shadow_gone(gone)


## `McssSetVanish`: stops (or lets go on) the Pokémon's own animation.
func mon_pause(who: Variant, on: bool) -> void:
	for slot: TBattleSlot in slots_of(who):
		var animated: TAnimatedSpeciesSprite = slot.sprite as TAnimatedSpeciesSprite
		if animated != null:
			_touched[slot] = true
			_paused[slot] = on
			animated.playing = not on


func _tween(slot: TBattleSlot, kind: int, type: int, from: Vector2, to: Vector2, frames: int, wait: int, times: int) -> void:
	var glide: Glide = Glide.new()
	var length: float = float(maxi(frames, 1))
	glide.slot = slot
	glide.kind = kind
	glide.type = type
	glide.value = from
	glide.start = from
	glide.goal = to
	glide.step_time = maxi(frames, 1)
	glide.step_time_reset = maxi(frames, 1)
	glide.wait_reset = wait
	glide.count = times * 2
	if type == MOVE_SWING or type == MOVE_SHAKE:
		glide.step = to / length
		if type == MOVE_SHAKE:
			glide.count *= 2
		if glide.count == 0:
			glide.count = 2
	else:
		glide.step = (to - from) / length
	var kept: Array[Glide] = []
	for other: Glide in _tweens:
		if other.slot != slot or other.kind != kind:
			kept.append(other)
	kept.append(glide)
	_tweens = kept


## `BtlvEffTool_Move`.
func _step_tweens() -> void:
	var kept: Array[Glide] = []
	for glide: Glide in _tweens:
		if not is_instance_valid(glide.slot):
			continue
		var done: bool = false
		if glide.wait != 0:
			glide.wait -= 1
		elif glide.type == MOVE_SWING or glide.type == MOVE_SHAKE:
			glide.wait = glide.wait_reset
			glide.value += glide.step
			glide.step_time -= 1
			if glide.step_time == 0:
				glide.count -= 1
				glide.step_time = glide.step_time_reset
				if glide.type == MOVE_SWING or glide.count & 1:
					glide.step = -glide.step
			if glide.count == 0:
				glide.value = glide.start
				done = true
		else:
			glide.wait = glide.wait_reset
			glide.value += glide.step
			glide.step_time -= 1
			if glide.step_time <= 0:
				glide.value = glide.goal
				done = true
		_set_value(glide.slot, glide.kind, glide.value)
		if not done:
			kept.append(glide)
	_tweens = kept


## What a script moves below its place is under the ground, and the ground hides it (Dig sinks
## the Pokémon into it): in B2W2 by the stage's depth, here by not drawing those rows.
func _fit_sunk(slot: TBattleSlot) -> void:
	var animated: TAnimatedSpeciesSprite = slot.sprite as TAnimatedSpeciesSprite
	if animated == null:
		return
	var below: float = animated.position.y - slot.rest_position.y
	animated.sunk = maxf(0.0, below / maxf(0.001, absf(animated.scale.y)))


func _set_value(slot: TBattleSlot, kind: int, value: Vector2) -> void:
	var sprite: Sprite2D = slot.sprite
	if sprite == null:
		return
	_touched[slot] = true
	match kind:
		KIND_POSITION:
			_offsets[slot] = value
			sprite.position = slot.rest_position + Vector2(value.x, -value.y) * TBw2Projection.slot_unit(slot, place_of(slot))
			_fit_sunk(slot)
		KIND_SCALE:
			_scales[slot] = value
			sprite.scale = slot.full_scale() * value
			_fit_sunk(slot)
		KIND_ROTATION:
			sprite.rotation = deg_to_rad(value.x)
		KIND_ALPHA:
			sprite.modulate.a = clampf(value.x, 0.0, 1.0)


# --- Particles ----------------------------------------------------------------------------------

## `EmitterAdd`: emitter `index` of particle resource `particle` on `from`, `offset_y` over its
## feet, aimed at `to` when it is another Pokémon. The scales (0 leaves the resource's own) are of
## the emitter's radius, its particles' life and size, and their speed.
func emit(particle: int, index: int, from: Variant, to: Variant, offset_y: float, radius: float, life: float, size: float, velocity: float) -> void:
	var emitter: TSplEmitter = _aimed_emitter(particle, index, from, to, offset_y)
	if emitter != null:
		emitter.apply_scales(_fx(radius), _fx(life), _fx(size), _fx(velocity))


## `EmitterAddOrtho`: the same on the orthographic view, drawn at one size wherever it is.
func emit_ortho(particle: int, index: int, from: Variant, _to: Variant, offset: Vector3, radius: float, life: float, size: float, velocity: float) -> void:
	var slot: TBattleSlot = _emit_slot(from, user)
	var emitter: TSplEmitter = _new_emitter(particle, index)
	if slot == null or emitter == null:
		return
	var place: int = place_of(slot)
	var projection: TBw2Projection = TBw2Projection.new()
	projection.setup(slot, place, slot, place)
	var at: Vector3 = projection.project(projection.from_world + Vector3(0.0, 0.0, TBw2Projection.EMITTER_Z) + offset)
	emitter.px_per_unit = TBw2Projection.ORTHO_PIXELS * TBw2Projection.slot_scale(slot, place)
	emitter.position = Vector2(at.x, at.y)
	emitter.apply_scales(_fx(radius), _fx(life), _fx(size), _fx(velocity))
	_add_emitter(emitter)


## `EmitterAddAt`: between two points of the stage (world units).
func emit_at(particle: int, index: int, from: Vector3, to: Vector3, offset_y: float, radius: float, life: float, size: float, velocity: float) -> void:
	var emitter: TSplEmitter = _new_emitter(particle, index)
	if emitter == null:
		return
	emitter.projection = _projection(user, target)
	emitter.origin = from + Vector3(0.0, offset_y, 0.0)
	emitter.apply_scales(_fx(radius), _fx(life), _fx(size), _fx(velocity))
	if not from.is_equal_approx(to):
		emitter.aim(to - from, false)
	_add_emitter(emitter)


## `EmitterMove`: an emitter that goes from `from` to `to` over `frames` steps (0: it stays on
## `from`, aimed at `to`): `motion` 1 straight, 2 along an arc `height` high, 3 the same slowing
## down, 4 straight from `to`, 5 and 6 waving up and down or sideways `turns` times.
func emit_moving(particle: int, index: int, motion: int, from: Variant, to: Variant, offset_y: float, frames: int, height: float, life: float, velocity: float, turns: float, _ortho: bool) -> void:
	var emitter: TSplEmitter = _aimed_emitter(particle, index, from, to, offset_y)
	if emitter == null:
		return
	emitter.apply_scales(4096, _fx(life), 4096, _fx(velocity))
	if motion == 0 or frames <= 0:
		return
	var from_slot: TBattleSlot = _emit_slot(from, user)
	var to_slot: TBattleSlot = _emit_slot(to, target)
	var lift: Vector3 = Vector3(0.0, offset_y, TBw2Projection.EMITTER_Z)
	var start: Vector3 = TBw2Projection.place_world(place_of(from_slot)) + lift
	var finish: Vector3 = TBw2Projection.place_world(place_of(to_slot)) + lift
	var work: Motion = Motion.new()
	work.emitter = emitter
	work.type = motion
	work.frames = frames
	work.angle_step = PI / float(frames) * (0.75 if motion == 3 else 1.0)
	work.turn_step = TAU / float(frames) * (turns if turns > 0.0 else 1.0)
	work.radius = start.distance_to(finish) * 0.5
	work.height = 0.0 if motion == 1 or motion == 4 else height
	if motion == 4:
		var swap: Vector3 = start
		start = finish
		finish = swap + start
	var direction: Vector3 = (finish - start).normalized() if not finish.is_equal_approx(start) else Vector3.RIGHT
	var axis: Vector3 = Vector3.RIGHT.cross(direction)
	work.basis = Basis(axis.normalized(), Vector3.RIGHT.angle_to(direction)) if axis.length_squared() > 0.000001 else Basis.IDENTITY
	work.origin = start
	_motions.append(work)


## `ParticleDelete`: the emitters of a particle resource stop.
func particle_delete(particle: int) -> void:
	for emitter: TSplEmitter in _emitters:
		if is_instance_valid(emitter) and emitter.resource_id == particle:
			emitter.stop()


func emitter_count() -> int:
	return _emitters.size()


func particle_count() -> int:
	var total: int = 0
	for emitter: TSplEmitter in _emitters:
		if is_instance_valid(emitter):
			total += emitter.particle_count()
	return total


## `BtlvEffvm_MoveEmitterArc`.
func _step_motions() -> void:
	var kept: Array[Motion] = []
	for work: Motion in _motions:
		if not is_instance_valid(work.emitter) or work.frames <= 0:
			continue
		work.frames -= 1
		work.angle += work.angle_step
		work.turn += work.turn_step
		var along: float = work.radius - cos(work.angle) * work.radius
		var local: Vector3 = Vector3(along, sin(work.angle) * work.height, 0.0)
		if work.type == 5:
			local = Vector3(along, sin(work.turn) * work.height, 0.0)
		elif work.type == 6:
			local = Vector3(along, 0.0, sin(work.turn) * work.height)
		work.emitter.move_to(work.origin + work.basis * local)
		kept.append(work)
	_motions = kept


func _fx(factor: float) -> int:
	return roundi(factor * 4096.0)


func _emit_slot(code: Variant, fallback: TBattleSlot) -> TBattleSlot:
	if code is int:
		var found: TBattleSlot = _first_of(code)
		return found if found != null else fallback
	return user if str(code).begins_with("attacker") else target


func _projection(from_slot: TBattleSlot, to_slot: TBattleSlot) -> TBw2Projection:
	var projection: TBw2Projection = TBw2Projection.new()
	projection.setup(from_slot, place_of(from_slot), to_slot, place_of(to_slot))
	return projection


func _new_emitter(particle: int, index: int) -> TSplEmitter:
	var emitter: TSplEmitter = TSplEmitter.create(PARTICLES_DIR.path_join(str(particle)), index)
	if emitter != null:
		emitter.resource_id = particle
		emitter.speed = speed
	return emitter


func _add_emitter(emitter: TSplEmitter) -> void:
	add_child(emitter)
	_emitters.append(emitter)


func _aimed_emitter(particle: int, index: int, from: Variant, to: Variant, offset_y: float) -> TSplEmitter:
	var from_slot: TBattleSlot = _emit_slot(from, user)
	var to_slot: TBattleSlot = _emit_slot(to, target)
	var emitter: TSplEmitter = _new_emitter(particle, index)
	if emitter == null or from_slot == null or to_slot == null:
		return null
	var projection: TBw2Projection = _projection(from_slot, to_slot)
	var lift: Vector3 = Vector3(0.0, offset_y, TBw2Projection.EMITTER_Z)
	emitter.projection = projection
	emitter.origin = projection.from_world + lift
	if from_slot != to_slot:
		emitter.aim(projection.to_world - projection.from_world, str(to).ends_with("mirrored"))
	_add_emitter(emitter)
	return emitter


# --- Sound --------------------------------------------------------------------------------------

## `PlaySE` on one of the DS's sound players (a new sound on a player replaces its last one; 5
## takes none): `pitch` in 64ths of a semitone, `volume` out of 127, after `delay` steps (which
## go by during a `wait_for` too). `pan` (a side or a Pokémon) is kept but not played.
func sound(stream: AudioStream, player: int, pan: Variant, pitch: int, volume: int, delay: int = 0) -> void:
	if delay > 0:
		_later(delay, &"sound", [stream, player, pan, pitch, volume, 0])
		return
	var playing: AudioStreamPlayer = _play_stream(stream, volume / 127.0, pow(2.0, pitch / PITCH_OCTAVE))
	if playing == null or player == 5:
		return
	var last: AudioStreamPlayer = _sound_of(player)
	if last != null:
		last.queue_free()
	_sounds[player] = playing
	_sound_pitch[player] = pitch


## `MoveSE`: the pitch (`param` 0) or the volume (1) of a player slides from `from` to `to` over
## `frames` steps, one every `step_wait` + 1, after `delay` steps; `type` 1 swings back and forth
## `count` times.
func sound_slide(player: int, type: int, param: int, from: int, to: int, frames: int, step_wait: int, count: int, delay: int = 0) -> void:
	if delay > 0:
		_later(delay, &"sound_slide", [player, type, param, from, to, frames, step_wait, count, 0])
		return
	var slide: Slide = Slide.new()
	slide.player = player
	slide.type = type
	slide.param = param
	slide.start = from
	slide.goal = to
	slide.value = float(from)
	slide.step = float(to - from) / float(maxi(frames, 1))
	slide.frames = frames
	slide.frames_reset = frames
	slide.wait_reset = step_wait
	slide.count = count * 2
	if type == 1 and slide.count == 0:
		slide.count = 2
	_slides.append(slide)


## `PanSE`: kept in the timeline; Tessera does not pan these sounds.
func sound_pan(_index: int, _type: int, _from: Variant, _to: Variant, _frames: int, _step_wait: int, _count: int, _delay: int = 0) -> void:
	pass


func sound_stop(player: int) -> void:
	for key: int in _sounds:
		var playing: AudioStreamPlayer = _sound_of(key)
		if (player < 0 or key == player) and playing != null:
			playing.stop()


## Runs a command `delay` steps from now, whatever the script is waiting for (B2W2's delayed
## sound tasks).
func _later(delay: int, method: StringName, args: Array) -> void:
	var pending: Call = Call.new()
	pending.time = float(delay)
	pending.method = method
	pending.args = args
	_delayed.append(pending)


func _step_delayed() -> void:
	var kept: Array[Call] = []
	for pending: Call in _delayed:
		pending.time -= 1.0
		if pending.time <= 0.0:
			callv(pending.method, pending.args)
		else:
			kept.append(pending)
	_delayed = kept


## The sound a DS sound player is playing, or null.
func _sound_of(player: int) -> AudioStreamPlayer:
	var value: Variant = _sounds.get(player)
	return value as AudioStreamPlayer if is_instance_valid(value) else null


## `BtlvEffvm_SeMoveTask`.
func _step_slides() -> void:
	var kept: Array[Slide] = []
	for slide: Slide in _slides:
		var done: bool = false
		if slide.wait != 0:
			slide.wait -= 1
		else:
			slide.wait = slide.wait_reset
			slide.value += slide.step
			var limit: int = slide.start if slide.count & 1 else slide.goal
			slide.value = maxf(slide.value, float(limit)) if slide.step < 0.0 else minf(slide.value, float(limit))
			var playing: AudioStreamPlayer = _sound_of(slide.player)
			if playing != null:
				if slide.param == SLIDE_PITCH:
					playing.pitch_scale = clampf(pow(2.0, slide.value / PITCH_OCTAVE), 0.01, 16.0)
				elif slide.param == SLIDE_VOLUME:
					playing.volume_db = linear_to_db(clampf(slide.value / 127.0, 0.001, 4.0))
			if slide.frames == 0:
				slide.frames = slide.frames_reset
				if slide.type == 1:
					slide.count -= 1
					if slide.count != 0:
						slide.step = -slide.step
					else:
						done = true
				else:
					done = true
			else:
				slide.frames -= 1
		if not done:
			kept.append(slide)
	_slides = kept
