class_name TBw2EffectPlayer
extends Node2D
## One battle effect of Black 2 / White 2, a typed port of NoomEngine's `Bw2EffectPlayer`: the
## weather starting (`rain`, `hail`, `sandstorm`, `sun`). `bw2_effects.json` holds the commands of
## pokebw2's effect scripts (`res/battle/animations/effects/NNN.s`), run at 60 steps per second as
## `btlv_effvm.c` does:
##   palette_fade   the stage fades towards a colour, `evy` out of 16, one step every `wait` + 1
##   mcss_pal_fade  the same for the Pokémon
##   se             a sound (`sfx/<name>.ogg`), after its delay in steps and at its pitch
##   emitter        SPL particles (`TSplEmitter`) on the orthographic view
##   wait_frames    waits that many steps
##   wait           waits until particles and fades are done
## The node is added to the layout as its last child (over the Pokémon) and adds a sibling layer
## before the first slot for the stage fade. Particles are screen effects: `center` is where the
## middle of the DS screen goes and `px_per_unit` how big a DS unit (32 DS pixels) is.

signal finished

## A sound's pitch is in 64ths of a semitone.
const PITCH_OCTAVE: float = 768.0
const DATA_PATH: String = "res://addons/tessera_pokebw2/battle/scene/effects/bw2/bw2_effects.json"
const PARTICLES_DIR: String = "res://addons/tessera_pokebw2/battle/scene/effects/bw2/particles"
const SOUNDS_DIR: String = "res://addons/tessera_pokebw2/battle/scene/effects/bw2/sfx"
const STEP: float = 1.0 / 60.0
const STAGE: StringName = &"stage"
const MONS: StringName = &"mons"
## An emitter's "from" that puts it on the Pokémon the effect is for (EFFVM_EMIT_ATTACKER).
const EMIT_ATTACKER: int = 9
## The size of one unit of the particles' projection on a Pokémon drawn at 1:1 (32 DS pixels).
const UNIT_PIXELS: float = 32.0

static var _data: Dictionary = {}
static var _loaded: bool = false


class Fade:
	var active: bool = true
	var evy: int = 0
	var target: int = 0
	var wait: int = 0
	var wait_frames: int = 0
	var color: Color = Color.BLACK


var effect_id: String = ""
var speed: float = 1.0
var center: Vector2 = Vector2(320.0, 180.0)
var px_per_unit: float = 80.0
var mute: bool = false
## The Pokémon the effect is for (a stat stage, a recovery): its emitters stand on it and the fades
## of "attacker" tint only it. Null for an effect of the whole field (the weather).
var user: TBattleSlot = null

var _space: Node2D = null
var _commands: Array = []
var _pc: int = 0
var _wait_frames: int = 0
var _waiting_all: bool = false
## Sounds a script plays some steps later: [steps left, name, volume, pitch].
var _late_sounds: Array[Array] = []
var _acc: float = 0.0
var _emitters: Array[TSplEmitter] = []
var _fades: Dictionary[StringName, Fade] = {}
var _fade_layer: Node2D = null
var _stage_amount: float = 0.0
var _stage_color: Color = Color.BLACK
var _done: bool = false
var _user_fade: bool = false
var _started: bool = false


static func commands_of(id: String) -> Array:
	if not _loaded:
		_loaded = true
		var file: JSON = load(DATA_PATH) as JSON if ResourceLoader.exists(DATA_PATH) else null
		if file != null and file.data is Dictionary:
			_data = file.data as Dictionary
	var entry: Dictionary = _data.get(id, {}) as Dictionary
	return entry.get("commands", []) as Array


static func has_effect(id: String) -> bool:
	return not commands_of(id).is_empty()


## Call after adding the node to the layout.
func setup(id: String, play_speed: float) -> void:
	effect_id = id
	speed = play_speed if play_speed > 0.0 else 1.0
	_commands = commands_of(id)
	_space = get_parent() as Node2D
	_fade_layer = Node2D.new()
	_fade_layer.name = &"EffectFade"
	_space.add_child(_fade_layer)
	_space.move_child(_fade_layer, _first_slot_index())
	_fade_layer.draw.connect(_draw_fade)
	_started = true
	_run_commands()


func is_done() -> bool:
	return _done


func emitter_count() -> int:
	return _emitters.size()


func particle_count() -> int:
	var total: int = 0
	for emitter: TSplEmitter in _emitters:
		if is_instance_valid(emitter):
			total += emitter.particle_count()
	return total


func stage_fade() -> Color:
	return Color(_stage_color.r, _stage_color.g, _stage_color.b, _stage_amount)


func _first_slot_index() -> int:
	for child: Node in _space.get_children():
		if child is TBattleSlot:
			return child.get_index()
	return 0


func _process(delta: float) -> void:
	if _done or not _started:
		return
	_acc += delta * speed
	var steps: int = 0
	while _acc >= STEP and steps < 8 and not _done:
		_acc -= STEP
		steps += 1
		_step()


func _exit_tree() -> void:
	for key: StringName in _fades:
		_apply_fade(key, 0, Color.BLACK)
	_fades.clear()
	if _fade_layer != null and is_instance_valid(_fade_layer) and not _fade_layer.is_queued_for_deletion():
		_fade_layer.queue_free()
	_fade_layer = null


func _step() -> void:
	for key: StringName in _fades:
		var fade: Fade = _fades[key]
		if not fade.active:
			continue
		if fade.wait == 0:
			fade.wait = fade.wait_frames
			_apply_fade(key, fade.evy, fade.color)
			if fade.evy == fade.target:
				fade.active = false
			elif fade.evy > fade.target:
				fade.evy -= 1
			else:
				fade.evy += 1
		else:
			fade.wait -= 1
	var waiting: Array[Array] = []
	for late: Array in _late_sounds:
		late[0] = int(late[0]) - 1
		if int(late[0]) <= 0:
			_play_sound(str(late[1]), int(late[2]), int(late[3]))
		else:
			waiting.append(late)
	_late_sounds = waiting
	var running: Array[TSplEmitter] = []
	for emitter: TSplEmitter in _emitters:
		if is_instance_valid(emitter) and not emitter.is_done():
			running.append(emitter)
	_emitters = running
	if _wait_frames > 0:
		_wait_frames -= 1
		if _wait_frames > 0:
			return
	if _waiting_all:
		if not _all_idle():
			return
		_waiting_all = false
	_run_commands()


func _all_idle() -> bool:
	if not _emitters.is_empty() or not _late_sounds.is_empty():
		return false
	for fade: Fade in _fades.values():
		if fade.active:
			return false
	return true


func _run_commands() -> void:
	while _pc < _commands.size():
		var command: Array = _commands[_pc] as Array
		_pc += 1
		match str(command[0]):
			"palette_fade":
				_start_fade(STAGE, command)
			"mcss_pal_fade":
				_user_fade = str(command[1]) == "attacker" and user != null
				_start_fade(MONS, command)
			"se":
				var delay: int = int(command[4]) if command.size() > 4 else 0
				var pitch: int = int(command[5]) if command.size() > 5 else 0
				if delay > 0:
					_late_sounds.append([delay, str(command[1]), int(command[3]), pitch])
				else:
					_play_sound(str(command[1]), int(command[3]), pitch)
			"emitter":
				_add_emitter(command)
			"wait_frames":
				_wait_frames = int(command[1])
				return
			"wait":
				_waiting_all = true
				return
	_done = true
	finished.emit()
	queue_free()


func _start_fade(key: StringName, command: Array) -> void:
	var bgr: int = int(command[5])
	var fade: Fade = Fade.new()
	fade.evy = int(command[2])
	fade.target = int(command[3])
	fade.wait_frames = int(command[4])
	fade.color = Color((bgr & 0x1f) / 31.0, ((bgr >> 5) & 0x1f) / 31.0, ((bgr >> 10) & 0x1f) / 31.0)
	_fades[key] = fade


func _apply_fade(key: StringName, evy: int, color: Color) -> void:
	var amount: float = clampf(evy / 16.0, 0.0, 1.0)
	if key == STAGE:
		_stage_amount = amount
		_stage_color = color
		if _fade_layer != null and is_instance_valid(_fade_layer):
			_fade_layer.queue_redraw()
		return
	if _space == null or not is_instance_valid(_space):
		return
	for child: Node in _space.get_children():
		var slot: TBattleSlot = child as TBattleSlot
		if slot != null and slot.sprite != null and (not _user_fade or slot == user):
			TBattleMechanicEffect.apply_silhouette(slot.sprite, amount, color)


func _draw_fade() -> void:
	if _stage_amount <= 0.0:
		return
	_fade_layer.draw_rect(Rect2(center - Vector2(4000.0, 4000.0), Vector2(8000.0, 8000.0)), Color(_stage_color.r, _stage_color.g, _stage_color.b, _stage_amount))


func _play_sound(sound: String, volume: int, pitch: int = 0) -> void:
	if mute:
		return
	var path: String = SOUNDS_DIR.path_join(sound + ".ogg")
	if not ResourceLoader.exists(path):
		return
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	if AudioServer.get_bus_index(TBattleMechanicEffect.SFX_BUS) >= 0:
		player.bus = TBattleMechanicEffect.SFX_BUS
	player.stream = load(path) as AudioStream
	player.volume_db = linear_to_db(clampf(volume / 127.0, 0.01, 1.0))
	player.pitch_scale = clampf(pow(2.0, float(pitch) / PITCH_OCTAVE), 0.01, 16.0)
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


func _add_emitter(command: Array) -> void:
	var emitter: TSplEmitter = TSplEmitter.create(PARTICLES_DIR.path_join(str(int(command[1]))), int(command[2]))
	if emitter == null:
		return
	var positions: Array = command[11] as Array
	var at: Array = (positions[0] as Dictionary)["at"] as Array
	var anchor: Vector2 = center
	emitter.px_per_unit = px_per_unit
	if int(command[3]) == EMIT_ATTACKER and user != null and is_instance_valid(user):
		var place: int = bw2_position(user)
		var spot: Dictionary = positions[mini(place, positions.size() - 1)] as Dictionary
		at = spot["at"] as Array
		var feet: Array = spot["feet"] as Array
		emitter.px_per_unit = UNIT_PIXELS * absf(user.full_scale().x)
		anchor = user.position - Vector2(float(feet[0]), -float(feet[1])) * emitter.px_per_unit
		if place % 2 == 1:
			emitter.apply_scales(int(command[7]), int(command[8]), int(command[9]), int(command[10]))
	emitter.speed = speed
	emitter.origin = Vector3(float(at[0]), float(at[1]), 0.0)
	emitter.position = anchor
	add_child(emitter)
	_emitters.append(emitter)


## B2W2's place (btlv_mcss.c: 0 and 1 in a single battle, 2 to 5 in a double one; even the
## player's, odd the foe's) of a slot of the layout the effect plays on.
func bw2_position(slot: TBattleSlot) -> int:
	var same_side: int = 0
	for child: Node in _space.get_children():
		var other: TBattleSlot = child as TBattleSlot
		if other != null and other.near == slot.near:
			same_side += 1
	var side: int = 0 if slot.near else 1
	return side if same_side < 2 else 2 + slot.index * 2 + side
