class_name TBattleEffects
extends Node
## Animations of the battle: switch in and out, faint, move use, hits, stat changes, form changes,
## the mechanics (Mega Evolution, Z-Power, Dynamax, Terastallization) and weather. Mega Evolution
## and Dynamax play their transitions (`mega_scene`, `dynamax_scene`) and a starting weather plays
## Black 2 / White 2's effect; the rest are placeholders.
## Each method is a hook point: extend this class and override any of them (the presenter awaits
## them, so the timeline waits for whatever they play), or connect to `effect_started`.

signal effect_started(effect: StringName, slot: TBattleSlot)

## The cells of a Ball's sheet and B2W2's animations of them (232.nanr), each `[cell, frames]`: the
## forward roll (animation 4) and the three shakes (animations 1 to 3).
const BALL_REST: int = 0
const BALL_OPEN: int = 10
const BALL_ROLL: Array = [[1, 4], [2, 4], [3, 4], [4, 4], [5, 4], [6, 4], [7, 4], [0, 4]]
const BALL_SHAKES: Array = [
	[[11, 1], [12, 1], [13, 7], [12, 2], [11, 2], [0, 1], [14, 1], [15, 2], [16, 6], [15, 5], [14, 4], [0, 1]],
	[[14, 4], [15, 7], [14, 2], [0, 1], [11, 3], [12, 7], [11, 6], [0, 1]],
	[[11, 7], [0, 3], [14, 4], [15, 8], [14, 7], [0, 1]],
]
## A sprite turned white, as B2W2 fades its palette to white.
const BALL_THROW_DIR: String = "res://addons/tessera_pokebw2/battle/scene/effects/balls/throw"
const BALL_LAND_DIR: String = "res://addons/tessera_pokebw2/battle/scene/effects/balls/land"
const BALL_OPEN_DIR: String = "res://addons/tessera_pokebw2/battle/scene/effects/balls/open"
const BALL_WHITE: Color = Color(8.0, 8.0, 8.0, 1.0)

@export var switch_time: float = 0.35
## A wild Pokémon as the battle opens (`wild_appear`, B2W2's effect 0x231, effects/000.s): how dark it
## starts (`McssPalFade` 12 of 16 towards black), the frames it stays so while the camera holds on
## it (the `wild_intro` shot holds 32), and the frames its colours take to come back (12 steps, one
## every 2 frames).
@export var wild_dark: float = 12.0 / 16.0
@export var wild_dark_frames: float = 32.0
@export var wild_light_frames: float = 24.0
## A Pokémon a trainer sends out (`send_out`): the frames the Ball spins where it opens before it
## does (measured on the real game: 34, the trainer going and `WaitFrames 5`); how many pixels one
## of B2W2's units is at the foe's place (measured: Patrat falls 3 units, 44 DS pixels; the foe's
## platform is about 2.1 times as wide here, and the camera frames the foe higher, so 30 keeps it
## under the top of the screen as in the game) and how many units over its place the Ball opens and
## the Pokémon comes out (`EmitterAdd 48` and `McssMoveXY` 0x4000); the species that come out on
## the ground (the `underground` flag of pokebw2's species data, `PERSONAL_NO_BOUNCE`); the sounds
## of landing, light, middle and heavy (`SEQ_SE_TOUJOU_*`).
@export var send_ball_frames: float = 34.0
## The Dynamax Ball a trainer throws (`dynamax_ball`): the same Ball as `send_out`'s, this many times
## as big and in this colour.
@export var dynamax_ball_size: float = 2.0
@export var dynamax_ball_tint: Color = Color(1.0, 0.35, 0.55)
## The player's throw (`send_out` with `from`, effect 0x234): the frames of the trainer's throw before
## the Ball leaves (`WaitFrames 34`), its flight (`EmitterMoveFromOrtho`, 30 frames), the frames
## from the throw to the Ball opening (30 then the trainer's 16-frame fade), how high the flight
## arcs in units, how big the Pokémon grows (`McssScale` 0xb33 over 0x800), and how much bigger a
## unit is on the player's side than on the foe's (1: B2W2's camera pulls far back for the throw,
## effect 0x232, so the player's Pokémon open about as high on the screen as the foe's; this stage
## keeps its framing).
@export var player_lead_frames: float = 34.0
@export var player_fly_frames: float = 30.0
@export var player_open_frames: float = 46.0
@export var player_arc: float = 3.0
@export var player_grow: float = 1.4
@export var near_unit: float = 1.0
## Frames after the Ball leaves before the player's trainer fades (`WaitFrames 30`).
@export var player_fade_after: float = 30.0
@export var send_unit: float = 30.0
@export var send_rise: float = 4.0
@export var send_no_bounce: PackedStringArray = PackedStringArray(["diglett", "dugtrio"])
@export var land_sounds: Array[AudioStream] = []
@export var faint_time: float = 0.5
@export var hit_time: float = 0.3
@export var pulse_time: float = 0.6
## Fainting as in NoomEngine (Essentials' BattlerFaint): the sprite stops on its frame, sinks at
## `faint_speed` pixels per second, is cut below `faint_cut` pixels under its feet and fades; the
## shadow goes in `shadow_fade_time`.
@export var faint_speed: float = 160.0
@export var faint_cut: float = 8.0
@export var shadow_fade_time: float = 0.12
## The Mega Evolution transition (`effects/mega_effect.tscn`); empty plays a short pulse.
@export var mega_scene: PackedScene
## Transitions of their own for a species' Mega Evolution or Primal Reversion, by the base species
## id (`kyogre`, `groudon`, `rayquaza`); the others play `mega_scene`.
@export var species_scenes: Dictionary[String, PackedScene] = {}
## The Dynamax and Gigantamax transition (`effects/dynamax_effect.tscn`); empty plays a red flash
## while growing.
@export var dynamax_scene: PackedScene
## The Terastallization transition: a `TBattleMechanicEffect` with a method
## `terastallize(slot, speed, color)` that plays it and may stay as the Pokémon's look. Empty
## (the default): a short pulse of the type's colour.
@export var tera_scene: PackedScene
## The Z-Power transition: a `TBattleMechanicEffect` with a method `z_power(slot, speed)` that
## plays it and may stay until `z_power_end` (its method `end`). Empty (the default): a short pulse of `z_tint`.
@export var z_scene: PackedScene
## Black 2 / White 2's effect (`TBw2EffectPlayer`: `rain`, `sun`, `sandstorm`, `hail`) played when a
## weather starts, by Showdown weather id. B2W2 has those four; the rest are Tessera's choice.
@export var weather_effects: Dictionary[String, String] = {
	"raindance": "rain",
	"primordialsea": "rain",
	"sunnyday": "sun",
	"desolateland": "sun",
	"sandstorm": "sandstorm",
	"hail": "hail",
	"snowscape": "hail",
}
## Where the middle of the DS screen goes on the stage, and the size of a DS particle unit (32 DS
## pixels): 80 fills the 640 pixels of the stage with the 8 units of the DS screen.
@export var weather_center: Vector2 = Vector2(320.0, 180.0)
@export var weather_px_per_unit: float = 80.0
## The animation of each field effect, by Showdown id (`TBattleFieldEffect` scenes in
## `effects/field/`): Black 2 / White 2's rooms and Tessera's terrains.
@export var field_scenes: Dictionary[String, PackedScene] = {}
## A Dynamaxed Pokémon is shown at `dynamax_scale` with `dynamax_tint`.
@export var dynamax_scale: float = 1.6
@export var dynamax_tint: Color = Color(1.0, 0.82, 0.86)
## The highest a giant may reach (pixels from the top): a Dynamaxed Pokémon that would go over it
## (a big Gigantamax form on the far side, its head out of the picture) is made only as big as fits,
## never under `giant_min` times its usual size. When it Dynamaxes it is measured on the screen as the camera shows it
## then; a raid's foe, which comes out giant under the opening's close-ups, on the stage as the
## command menu's view shows it (the layout's y). Negative: always `dynamax_scale`.
@export var dynamax_top_margin: float = -1.0
## The least a fitted giant is grown (`dynamax_top_margin`), in its usual sizes: under 1 a big
## Gigantamax form may be drawn smaller than its usual size, as its sheet is already bigger.
@export var giant_min: float = 0.8
@export var dynamax_flash: Color = Color(2.0, 0.6, 0.6)
@export var stat_up_tint: Color = Color(0.6, 0.8, 1.6)
@export var stat_down_tint: Color = Color(1.6, 0.7, 0.6)
@export var mega_tint: Color = Color(2.2, 2.0, 2.4)
## The thrown Poké Ball, as B2W2's capture (effect 009): the sheet of the Ball used, `<item id>.png`
## in `ball_sheets` (17 cells of `ball_cell` in a row, tools/pokebw2/import_battle_balls.py; a Ball
## without one shows `ball_default`'s). Thrown from `ball_from` (on the stage) it rolls through the
## air, opens on the Pokémon, which turns white and is drawn up into it, comes back white, falls
## rolling, bounces and rocks once per shake with B2W2's own frames.
@export_dir var ball_sheets: String = "res://addons/tessera_pokebw2/battle/scene/effects/balls"
@export var ball_default: String = "pokeball"
@export var ball_cell: Vector2i = Vector2i(32, 32)
@export var ball_scale: float = 2.0
@export var ball_from: Vector2 = Vector2(60.0, 300.0)
@export var ball_arc: float = 140.0
## The times of B2W2's capture (effect 009, at 60 frames a second): the Ball flies for 40 frames,
## the Pokémon goes in over 20 and the Ball waits 20 more, falls for 12, bounces (14 frames, then 4)
## and rests 40; each shake rocks the Ball and lasts 65, 70 and 75 frames.
@export var ball_throw_time: float = 40.0 / 60.0
@export var ball_take_time: float = 20.0 / 60.0
@export var ball_fall_time: float = 12.0 / 60.0
@export var ball_rest_time: float = 40.0 / 60.0
@export var ball_shake_times: PackedFloat32Array = [65.0 / 60.0, 70.0 / 60.0, 75.0 / 60.0]
@export var ball_caught_tint: Color = Color(0.55, 0.55, 0.6)
## B2W2's sounds: a Pokémon fainting (effect 010) and the capture's (effect 009): the throw, the
## Ball opening (the Pokémon going in or breaking out), closing, bouncing, each shake and the catch.
@export var faint_sound: AudioStream
@export var ball_throw_sound: AudioStream
@export var ball_open_sound: AudioStream
@export var ball_close_sound: AudioStream
@export var ball_bounce_sound: AudioStream
@export var ball_shake_sound: AudioStream
@export var ball_caught_sound: AudioStream
@export var z_tint: Color = Color(2.2, 1.9, 0.9)

## Where move animation scenes are looked for (`<Showdown move id>.tscn`), first match wins:
## Pokémon Essentials' (the Sky base), then Black 2 / White 2's. Put a project's own folder first
## to replace one. Scenes are made by `tools/pokebw2/import_move_animations.py`.
@export var move_animation_dirs: PackedStringArray = [
	"res://addons/tessera_pokebw2/battle/animations/sky/moves",
	"res://addons/tessera_pokebw2/battle/animations/bw2/moves",
]

var speed: float = 1.0

var _mega_effects: Dictionary[TBattleSlot, TBattleMegaEffect] = {}
var _z_effects: Dictionary[TBattleSlot, TBattleMechanicEffect] = {}
var _dynamax_effects: Dictionary[TBattleSlot, TBattleDynamaxEffect] = {}
var _field_effects: Dictionary[String, TBattleFieldEffect] = {}
var _ball: Sprite2D = null


func switch_in(slot: TBattleSlot) -> void:
	effect_started.emit(&"switch_in", slot)
	var sprite: Sprite2D = slot.sprite
	if sprite == null:
		return
	slot.reset_sprite()
	var rest: Vector2 = sprite.scale
	var tint: Color = sprite.modulate
	sprite.scale = rest * 0.1
	sprite.modulate = Color(tint.r, tint.g, tint.b, 0.0)
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", rest, switch_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "modulate", tint, switch_time * 0.6)
	await _play(tween)


## A wild Pokémon as the battle opens, as B2W2's effect 0x231 (effects/000.s): no coming in, it is on
## its place from the first frame, darkened (`wild_dark`, black) while the camera holds
## (`wild_dark_frames`); then `on_light` (the cry: `PlayCry`) and its colours come back over
## `wild_light_frames`. B2W2 turns the camera round it meanwhile (`CameraRotate`), which a flat stage
## does not do.
func wild_appear(slot: TBattleSlot, on_light: Callable = Callable()) -> void:
	effect_started.emit(&"wild_appear", slot)
	var sprite: Sprite2D = slot.sprite
	if sprite == null:
		if on_light.is_valid():
			on_light.call()
		return
	slot.reset_sprite()
	if speed <= 0.0:
		if on_light.is_valid():
			on_light.call()
		return
	var frame: float = 1.0 / 60.0
	TBattleMechanicEffect.apply_silhouette(sprite, wild_dark, Color.BLACK)
	var hold: Tween = _tween()
	hold.tween_interval(wild_dark_frames * frame)
	await _play(hold)
	if on_light.is_valid():
		on_light.call()
	var light: Callable = func(amount: float) -> void: TBattleMechanicEffect.apply_silhouette(sprite, amount, Color.BLACK)
	var back: Tween = _tween()
	back.tween_method(light, wild_dark, 0.0, wild_light_frames * frame)
	await _play(back)
	TBattleMechanicEffect.apply_silhouette(sprite, 0.0, Color.BLACK)


## A Pokémon a trainer standing on the field sends out, as B2W2's effect 0x239 (effects/008.s),
## timed on the real game: 6 frames in, the Ball shows `send_rise` units over the Pokémon's place
## and spins there while the trainer goes (`EmitterAdd 48`, the Ball's own particle,
## `effects/balls/throw/<ball>/`, at the stage's size: `send_unit` pixels a unit), then opens with
## the Ball's burst (`_burst`) and `on_open` (the cry). The Pokémon comes out there white
## (`McssPalFade` 16 towards white, the silhouette shader) and grows to 1.2 over 32 frames; it takes
## its size back over 16 and comes down 1 unit while its colours come back over 28, then falls the
## rest in 10 frames (`McssMoveXY`) and lands with a sound by its weight (`_land`). A species that
## does not bounce (`send_no_bounce`) comes out on the ground and makes no sound.
##
## With `from` (a point of the slot's space) it is the player's throw instead, effect 0x234
## (effects/003.s): `player_lead_frames` into the trainer's throw, the Ball flies from `from` to
## where it opens in `player_fly_frames`, arcing `player_arc` units, and opens
## `player_open_frames` after the throw; the Pokémon grows to `player_grow`; the player's side is
## nearer, a unit is `near_unit` times bigger.
func send_out(slot: TBattleSlot, ball_id: String = "", on_open: Callable = Callable(), from: Vector2 = Vector2.INF) -> void:
	effect_started.emit(&"send_out", slot)
	var sprite: Sprite2D = slot.sprite
	var space: Node2D = slot.get_parent() as Node2D
	if sprite == null or space == null or speed <= 0.0:
		if on_open.is_valid():
			on_open.call()
		await switch_in(slot)
		return
	var frame: float = 1.0 / 60.0
	var thrown: bool = from.is_finite()
	var unit: float = send_unit * (near_unit if slot.near else 1.0)
	var species: BattleSpecies = BattleDex.get_species(slot.mon.species) if slot.mon != null else null
	var bounces: bool = species == null or not send_no_bounce.has(str(species.id))
	var rise: float = send_rise * unit if bounces else 0.0
	slot.reset_sprite()
	var rest: Vector2 = sprite.scale
	var tint: Color = sprite.modulate
	var home: Vector2 = sprite.position
	sprite.visible = false
	var wait: Tween = _tween()
	wait.tween_interval((player_lead_frames if thrown else 6.0) * frame)
	await _play(wait)
	_sound(ball_throw_sound)
	var opening: Vector2 = slot.position + Vector2(0.0, -maxf(rise, unit))
	var ball: TSplEmitter = TSplEmitter.create(_ball_particles(BALL_THROW_DIR, ball_id), 0)
	var hold: Tween = _tween()
	if ball != null:
		ball.px_per_unit = unit
		ball.speed = speed
		ball.position = from if thrown else opening
		ball.z_index = 2
		space.add_child(ball)
		if thrown:
			var start: Vector2 = from
			var arc: float = player_arc * unit
			var fly: Callable = func(t: float) -> void:
				ball.position = start.lerp(opening, t) + Vector2(0.0, -arc * 4.0 * t * (1.0 - t))
			hold.tween_method(fly, 0.0, 1.0, player_fly_frames * frame)
	hold.tween_interval(((player_open_frames - player_fly_frames) if thrown else send_ball_frames) * frame)
	await _play(hold)
	if ball != null:
		ball.queue_free()
	_sound(ball_open_sound)
	_burst(space, ball_id, opening)
	if on_open.is_valid():
		on_open.call()
	sprite.visible = true
	sprite.scale = Vector2.ZERO
	sprite.modulate = tint
	sprite.position = home + Vector2(0.0, -rise)
	TBattleMechanicEffect.apply_silhouette(sprite, 1.0, Color.WHITE)
	var grow: Tween = _tween()
	grow.tween_property(sprite, "scale", rest * (player_grow if thrown else 1.2), 32.0 * frame)
	await _play(grow)
	var whiten: Callable = func(amount: float) -> void: TBattleMechanicEffect.apply_silhouette(sprite, amount, Color.WHITE)
	var settle: Tween = _tween()
	settle.set_parallel(true)
	settle.tween_property(sprite, "scale", rest, 16.0 * frame)
	if bounces:
		settle.tween_property(sprite, "position", home + Vector2(0.0, -rise + unit), 16.0 * frame)
	settle.tween_method(whiten, 1.0, 0.0, 28.0 * frame)
	await _play(settle)
	TBattleMechanicEffect.apply_silhouette(sprite, 0.0, Color.WHITE)
	if not bounces:
		return
	var fall: Tween = _tween()
	fall.tween_property(sprite, "position", home, 10.0 * frame)
	await _play(fall)
	await _land(space, slot, species.weight_kg if species != null else 0.0)


## A trainer's Dynamax Ball: the Ball a trainer sends a Pokémon out with (`send_out` without `from`,
## effect 008: it spins where it opens for `send_ball_frames`), `dynamax_ball_size` times as big and
## tinted `dynamax_ball_tint`, with its sounds; it does not open (the Dynamax effect opens it).
func dynamax_ball(slot: TBattleSlot, ball_id: String = "") -> void:
	var space: Node2D = slot.get_parent() as Node2D
	if space == null or speed <= 0.0:
		return
	var frame: float = 1.0 / 60.0
	var unit: float = send_unit * (near_unit if slot.near else 1.0)
	var wait: Tween = _tween()
	wait.tween_interval(6.0 * frame)
	await _play(wait)
	_sound(ball_throw_sound)
	var ball: TSplEmitter = TSplEmitter.create(_ball_particles(BALL_THROW_DIR, ball_id), 0)
	if ball != null:
		ball.px_per_unit = unit * dynamax_ball_size
		ball.speed = speed
		ball.position = slot.position + Vector2(0.0, -send_rise * unit)
		ball.z_index = 2
		ball.modulate = dynamax_ball_tint
		space.add_child(ball)
	var hold: Tween = _tween()
	hold.tween_interval(send_ball_frames * frame)
	await _play(hold)
	if ball != null:
		ball.queue_free()
	_sound(ball_open_sound)


## A Pokémon sent out touches the ground (effect 008): under 50 kg `land_sounds[0]`; from 50 kg
## `land_sounds[1]` and the stage shakes half a unit; from 150 kg `land_sounds[2]`, the dust of
## particles 325 (`effects/balls/land/`, emitter 2) and a shake of a unit (`CameraMove` up and down
## twice, 2 frames each).
## `dust_now`: the dust starts at once (a Dynamax landing) instead of after its emitter's own start
## delay, which is timed for a Pokémon dropping out of its Ball.
func _land(space: Node2D, slot: TBattleSlot, weight_kg: float, dust_now: bool = false) -> void:
	var size: int = 2 if weight_kg >= 150.0 else (1 if weight_kg >= 50.0 else 0)
	if size < land_sounds.size():
		_sound(land_sounds[size])
	if size == 2:
		var dust: TSplEmitter = TSplEmitter.create(BALL_LAND_DIR, 2)
		if dust != null:
			dust.px_per_unit = send_unit
			dust.skip_start_delay = dust_now
			dust.speed = speed
			dust.position = slot.position
			space.add_child(dust)
			_free_when_done(dust)
	if size == 0:
		return
	var reach: float = send_unit * (1.0 if size == 2 else 0.5)
	var home: Vector2 = space.position
	var shake: Tween = _tween()
	for i: int in 2:
		shake.tween_property(space, "position", home + Vector2(0.0, reach), 2.0 / 60.0)
		shake.tween_property(space, "position", home, 2.0 / 60.0)
	await _play(shake)
	space.position = home


## The player's trainer throwing (effect 0x234 on its back sprite): its throw animation (sequence 1),
## then `player_fade_after` frames after the Ball left it darkens and fades over 16 frames and goes.
func player_throw(trainer: TBattleTrainerSprite) -> void:
	if trainer == null or not trainer.visible:
		return
	var frame: float = 1.0 / 60.0
	trainer.speed = speed
	trainer.play(1)
	if speed <= 0.0:
		trainer.visible = false
		return
	var wait: Tween = _tween()
	wait.tween_interval((player_lead_frames + player_fade_after) * frame)
	await _play(wait)
	var fade: Tween = _tween()
	fade.set_parallel(true)
	fade.tween_property(trainer, "modulate", Color(0.0, 0.0, 0.0, 1.0 / 31.0), 16.0 * frame)
	await _play(fade)
	trainer.visible = false
	trainer.modulate = Color.WHITE


## Effect 008's `EmitterAddAll 3`: every emitter of the Ball's opening particles
## (`effects/balls/open/<ball>/`, the Poké Ball's for a Ball without its own) where the Ball opens,
## at the stage's size there (`send_unit` pixels a unit, as the game draws them in the 3D stage).
func _burst(space: Node2D, ball_id: String, at: Vector2) -> void:
	var folder: String = _ball_particles(BALL_OPEN_DIR, ball_id)
	if folder.is_empty():
		return
	var index: int = 0
	while true:
		var emitter: TSplEmitter = TSplEmitter.create(folder, index)
		if emitter == null:
			break
		emitter.px_per_unit = send_unit
		emitter.speed = speed
		emitter.position = at
		emitter.z_index = 2
		space.add_child(emitter)
		_free_when_done(emitter)
		index += 1


## The folder of `ball_id`'s particles in `dir`, the Poké Ball's for a Ball without its own; empty
## when neither is there.
func _ball_particles(dir: String, ball_id: String) -> String:
	for id: String in [ball_id, ball_default]:
		var path: String = dir.path_join(id)
		if not id.is_empty() and ResourceLoader.exists(path.path_join("texture00.png")):
			return path
	return ""


func _free_when_done(emitter: TSplEmitter) -> void:
	while is_instance_valid(emitter) and not emitter.is_done():
		await get_tree().process_frame
	if is_instance_valid(emitter):
		emitter.queue_free()


func switch_out(slot: TBattleSlot) -> void:
	effect_started.emit(&"switch_out", slot)
	var sprite: Sprite2D = slot.sprite
	if sprite == null or not sprite.visible:
		return
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", sprite.scale * 0.1, switch_time)
	tween.tween_property(sprite, "modulate:a", 0.0, switch_time)
	await _play(tween)
	sprite.visible = false


func faint(slot: TBattleSlot) -> void:
	effect_started.emit(&"faint", slot)
	var sprite: Sprite2D = slot.sprite
	if sprite == null or not sprite.visible:
		return
	_sound(faint_sound)
	if slot.shadow != null and slot.shadow.visible:
		var fade: Tween = _tween()
		fade.tween_property(slot.shadow, "modulate:a", 0.0, shadow_fade_time)
	var animated: TAnimatedSpeciesSprite = sprite as TAnimatedSpeciesSprite
	if animated != null:
		animated.freeze()
	var drop: float = 48.0
	var duration: float = faint_time
	var full: Rect2 = Rect2()
	var crop: bool = sprite.texture != null and not sprite.centered
	var factor: float = maxf(0.001, sprite.scale.y)
	if crop:
		full = sprite.region_rect if sprite.region_enabled else Rect2(Vector2.ZERO, sprite.texture.get_size())
		sprite.region_enabled = true
		sprite.region_rect = full
		drop = maxf(faint_cut - sprite.offset.y * factor, 24.0)
		duration = maxf(faint_time, drop / maxf(1.0, faint_speed))
	var start_y: float = sprite.position.y
	var top: float = sprite.offset.y
	var cut: float = faint_cut
	var sink: Callable = func(distance: float) -> void:
		sprite.position.y = start_y + distance
		if crop:
			var shown: float = clampf((cut - distance) / factor - top, 0.0, full.size.y)
			sprite.region_rect = Rect2(full.position, Vector2(full.size.x, shown))
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_method(sink, 0.0, drop, duration)
	tween.tween_property(sprite, "modulate:a", 0.0, duration)
	await _play(tween)
	sprite.visible = false


## A Poké Ball thrown at `slot`'s Pokémon: the throw, the Pokémon drawn into the Ball, the drop, one
## shake per `shakes`. Caught, the Ball stays (darkened) until `clear_ball`; not caught, it opens
## and the Pokémon comes back out.
func throw_ball(slot: TBattleSlot, shakes: int, caught: bool, ball_id: String = "") -> void:
	effect_started.emit(&"ball", slot)
	clear_ball()
	var space: Node2D = slot.get_parent() as Node2D
	var sheet: Texture2D = _ball_sheet(ball_id)
	if space == null or speed <= 0.0 or sheet == null:
		if caught and slot.sprite != null:
			slot.sprite.visible = false
		return
	_ball = Sprite2D.new()
	_ball.name = &"EffectBall"
	_ball.texture = sheet
	_ball.region_enabled = true
	_ball.scale = Vector2(ball_scale, ball_scale)
	_ball.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ball_cell(BALL_REST)
	space.add_child(_ball)
	var frame: float = 1.0 / 60.0
	var feet: Vector2 = slot.position
	var above: Vector2 = feet + Vector2(0.0, -48.0)
	var ground: Vector2 = feet + Vector2(0.0, -ball_cell.y * 0.25 * ball_scale)
	var start: Vector2 = ball_from
	var arc: float = ball_arc
	var ball: Sprite2D = _ball
	var fly: Callable = func(t: float) -> void:
		ball.position = start.lerp(above, t) + Vector2(0.0, -arc * 4.0 * t * (1.0 - t))
	_sound(ball_throw_sound)
	var roll: Tween = _ball_frames(BALL_ROLL, true)
	var throw: Tween = _tween()
	throw.tween_method(fly, 0.0, 1.0, ball_throw_time)
	await _play(throw)
	roll.kill()
	_ball_cell(BALL_OPEN)
	var sprite: Sprite2D = slot.sprite
	_sound(ball_open_sound)
	if sprite != null and sprite.visible:
		var whiten: Tween = _tween()
		whiten.tween_property(sprite, "modulate", BALL_WHITE, 8.0 * frame)
		await _play(whiten)
		var take: Tween = _tween()
		take.set_parallel(true)
		take.tween_property(sprite, "position", sprite.position + (above - feet), ball_take_time)
		take.tween_property(sprite, "scale", Vector2.ZERO, ball_take_time)
		await _play(take)
		sprite.visible = false
	_ball_cell(BALL_REST)
	_ball.modulate = BALL_WHITE
	_sound(ball_close_sound)
	var settle: Tween = _tween()
	settle.tween_interval(ball_take_time)
	settle.tween_property(_ball, "modulate", Color.WHITE, 8.0 * frame)
	await _play(settle)
	roll = _ball_frames(BALL_ROLL, false)
	var drop: Tween = _tween()
	drop.tween_property(_ball, "position", ground, ball_fall_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_callback(_sound.bind(ball_bounce_sound))
	drop.tween_property(_ball, "position", ground + Vector2(0.0, -20.0), 7.0 * frame).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	drop.tween_property(_ball, "position", ground, 7.0 * frame).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_callback(_sound.bind(ball_bounce_sound))
	drop.tween_property(_ball, "position", ground + Vector2(0.0, -8.0), 2.0 * frame)
	drop.tween_property(_ball, "position", ground, 2.0 * frame)
	drop.tween_callback(_sound.bind(ball_bounce_sound))
	drop.tween_interval(ball_rest_time)
	await _play(drop)
	roll.kill()
	_ball_cell(BALL_REST)
	for i: int in shakes:
		var total: float = ball_shake_times[mini(i, ball_shake_times.size() - 1)] if not ball_shake_times.is_empty() else 1.0
		_sound(ball_shake_sound)
		var rock: Tween = _ball_frames(BALL_SHAKES[mini(i, BALL_SHAKES.size() - 1)], false)
		var shake: Tween = _tween()
		shake.tween_interval(total)
		await _play(shake)
		rock.kill()
		_ball_cell(BALL_REST)
	if caught:
		var dim: Tween = _tween()
		dim.tween_callback(_sound.bind(ball_caught_sound))
		dim.tween_property(_ball, "modulate", ball_caught_tint, 8.0 * frame)
		await _play(dim)
		return
	_ball_cell(BALL_OPEN)
	_sound(ball_open_sound)
	if sprite != null:
		slot.reset_sprite()
		sprite.visible = true
		var rest: Vector2 = sprite.scale
		var tint: Color = sprite.modulate
		sprite.scale = Vector2.ZERO
		sprite.modulate = BALL_WHITE
		var out: Tween = _tween()
		out.set_parallel(true)
		out.tween_property(sprite, "scale", rest, switch_time)
		out.tween_property(sprite, "modulate", tint, switch_time)
		out.tween_property(_ball, "modulate:a", 0.0, switch_time)
		await _play(out)
	clear_ball()


## The sheet of a Ball by its item id, the default Ball's when it has none.
func _ball_sheet(ball_id: String) -> Texture2D:
	for id: String in [ball_id, ball_default]:
		var path: String = ball_sheets.path_join(id + ".png")
		if not id.is_empty() and ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null


func _ball_cell(cell: int) -> void:
	if _ball != null and is_instance_valid(_ball):
		_ball.region_rect = Rect2(Vector2(cell * ball_cell.x, 0.0), Vector2(ball_cell))


## Plays cells of the Ball's sheet, each `[cell, frames]` at 60 frames a second, once or over and
## over; the tween is killed by whoever started it.
func _ball_frames(cells: Array, loop: bool) -> Tween:
	var tween: Tween = _tween()
	if loop:
		tween.set_loops()
	for step: Array in cells:
		tween.tween_callback(_ball_cell.bind(int(step[0])))
		tween.tween_interval(float(step[1]) / 60.0)
	return tween


func clear_ball() -> void:
	if _ball != null and is_instance_valid(_ball):
		_ball.queue_free()
	_ball = null


func move_used(slot: TBattleSlot, _move_id: String) -> void:
	effect_started.emit(&"move", slot)
	var sprite: Sprite2D = slot.sprite
	if sprite == null or not sprite.visible:
		return
	var lunge: Vector2 = Vector2(12.0, -6.0) if slot.near else Vector2(-12.0, 6.0)
	var tween: Tween = _tween()
	tween.tween_property(sprite, "position", slot.rest_position + lunge, 0.1)
	tween.tween_property(sprite, "position", slot.rest_position, 0.12)
	await _play(tween)


## The animation scene of a move used by `user`, or null (`TBattleMoveAnimation.find`).
func move_animation(user: TBattleSlot, move_id: String) -> PackedScene:
	if user == null or speed <= 0.0 or not user.get_parent() is Node2D:
		return null
	return TBattleMoveAnimation.find(move_animation_dirs, move_id, not user.near)


## Plays a move's animation scene on the layout the user is in, and returns when it is over. An
## Essentials "OppMove" scene (`<id>_opp.tscn`) gets the user and the target swapped. False when
## the move has no scene.
func play_move_animation(user: TBattleSlot, target: TBattleSlot, move_id: String, variant: int, camera: TBattleCamera) -> bool:
	var scene: PackedScene = move_animation(user, move_id)
	if scene == null:
		return false
	var animation: TBattleMoveAnimation = scene.instantiate() as TBattleMoveAnimation
	if animation == null:
		return false
	effect_started.emit(&"move", user)
	var aimed: TBattleSlot = target if target != null else user
	user.get_parent().add_child(animation)
	if scene.resource_path.get_file().get_basename().ends_with("_opp"):
		animation.setup(aimed, user, camera, move_id, speed)
	else:
		animation.setup(user, aimed, camera, move_id, speed)
	await animation.play(variant)
	return true


func hit(slot: TBattleSlot) -> void:
	effect_started.emit(&"hit", slot)
	var sprite: Sprite2D = slot.sprite
	if sprite == null or not sprite.visible:
		return
	var tween: Tween = _tween()
	var step: float = hit_time / 6.0
	for i: int in 3:
		tween.tween_property(sprite, "modulate:a", 0.2, step)
		tween.tween_property(sprite, "modulate:a", slot.body_tint.a, step)
	await _play(tween)


func stat_change(slot: TBattleSlot, up: bool) -> void:
	effect_started.emit(&"stat_up" if up else &"stat_down", slot)
	if not await _play_on(slot, "stat_up" if up else "stat_down"):
		await _flash(slot, stat_up_tint if up else stat_down_tint)


## A status on a Pokémon (`slp`, `psn`, `brn`, `frz`, `par`, `confusion`, `attract`): B2W2's
## effects 037 to 043, as it gets the status and each time the status stops or hurts it.
func status(slot: TBattleSlot, status_id: String) -> void:
	effect_started.emit(StringName("status_" + status_id), slot)
	await _play_on(slot, "status_" + status_id)


## A move holding a Pokémon (Bind, Wrap, Fire Spin, Magma Storm, Clamp, Whirlpool, Sand Tomb, by
## Showdown id) hurts it at the end of a turn: B2W2's effects 069 to 075 (`ConditionEndTurnBind`).
func trap(slot: TBattleSlot, move_id: String) -> void:
	effect_started.emit(StringName("trap_" + move_id), slot)
	await _play_on(slot, "trap_" + move_id)


## A Pokémon gets HP back from an item or an ability: B2W2's recovery effect (046), or the one of
## an item of the bag being used on it (045) with `from_bag`.
func heal(slot: TBattleSlot, from_bag: bool = false) -> void:
	effect_started.emit(&"heal", slot)
	await _play_on(slot, "use_item" if from_bag else "heal")


## Plays one of Black 2 / White 2's effects on a Pokémon (`TBw2EffectPlayer` with `user`), on the
## layout the slot is in. False when the effect is not there or effects are off.
func _play_on(slot: TBattleSlot, effect_id: String) -> bool:
	var space: Node2D = slot.get_parent() as Node2D if slot != null else null
	if space == null or speed <= 0.0 or not TBw2EffectPlayer.has_effect(effect_id):
		return false
	var player: TBw2EffectPlayer = TBw2EffectPlayer.new()
	player.name = "Effect_" + effect_id
	player.user = slot
	space.add_child(player)
	player.setup(effect_id, speed)
	if not player.is_done():
		await player.finished
	return true


func form_change(slot: TBattleSlot, sheet: TSpeciesSheet, tint: Color) -> void:
	effect_started.emit(&"form_change", slot)
	var sprite: Sprite2D = slot.sprite
	if sprite == null:
		slot.set_sheet(sheet, tint)
		return
	var tween: Tween = _tween()
	tween.tween_property(sprite, "modulate", Color(3.0, 3.0, 3.0, 1.0), pulse_time * 0.5)
	await _play(tween)
	slot.set_sheet(sheet, tint)
	var back: Tween = _tween()
	back.tween_property(sprite, "modulate", slot.body_tint, pulse_time * 0.5)
	await _play(back)


## Mega Evolution: the stage goes dark and light wraps the Pokémon; `swap` (the change to the
## Mega form) is called under the light. `mega_end` brings the light back, after the message.
func mega(slot: TBattleSlot, swap: Callable = Callable()) -> void:
	effect_started.emit(&"mega", slot)
	await _transition(slot, swap)


func mega_end(slot: TBattleSlot) -> void:
	var effect: TBattleMegaEffect = _mega_effects.get(slot)
	_mega_effects.erase(slot)
	if effect != null and is_instance_valid(effect):
		await effect.restore()


## Primal Reversion: as `mega`, with the species' own scene; `mega_end` ends it too.
func primal(slot: TBattleSlot, swap: Callable = Callable()) -> void:
	effect_started.emit(&"primal", slot)
	await _transition(slot, swap)


func transition_scene(slot: TBattleSlot) -> PackedScene:
	if slot.mon != null:
		var base: String = TBattleSpriteProvider.to_id(slot.mon.species.get_slice("-", 0))
		var own: PackedScene = species_scenes.get(base)
		if own != null:
			return own
	return mega_scene


func _transition(slot: TBattleSlot, swap: Callable) -> void:
	var scene: PackedScene = transition_scene(slot)
	if not _can_play(slot, scene):
		if swap.is_valid():
			swap.call()
		await _pulse(slot, mega_tint)
		return
	var effect: TBattleMegaEffect = scene.instantiate() as TBattleMegaEffect
	slot.get_parent().add_child(effect)
	effect.setup(slot, speed)
	_mega_effects[slot] = effect
	await effect.darken()
	await effect.envelop(swap)


func ultra_burst(slot: TBattleSlot) -> void:
	effect_started.emit(&"ultra_burst", slot)
	await _pulse(slot, z_tint)


func z_power(slot: TBattleSlot) -> void:
	effect_started.emit(&"z_power", slot)
	if _can_play(slot, z_scene):
		var effect: TBattleMechanicEffect = z_scene.instantiate() as TBattleMechanicEffect
		if effect != null and effect.has_method(&"z_power"):
			slot.get_parent().add_child(effect)
			_z_effects[slot] = effect
			await effect.call(&"z_power", slot, speed)
			return
		if effect != null:
			effect.free()
	await _pulse(slot, z_tint)


## After the Z-Power's messages: the transition of `z_scene`, if it stayed, ends (its `end`).
func z_power_end(slot: TBattleSlot) -> void:
	var effect: TBattleMechanicEffect = _z_effects.get(slot)
	_z_effects.erase(slot)
	if effect != null and is_instance_valid(effect) and not effect.is_queued_for_deletion() and effect.has_method(&"end"):
		await effect.call(&"end")


func terastallize(slot: TBattleSlot, color: Color) -> void:
	effect_started.emit(&"terastallize", slot)
	if _can_play(slot, tera_scene):
		var effect: TBattleMechanicEffect = tera_scene.instantiate() as TBattleMechanicEffect
		if effect != null and effect.has_method(&"terastallize"):
			slot.get_parent().add_child(effect)
			await effect.call(&"terastallize", slot, speed, color)
			return
		if effect != null:
			effect.free()
	await _pulse(slot, Color(color.r * 2.0, color.g * 2.0, color.b * 2.0, 1.0))


## Dynamax starts (`on`) or ends. `sheet`, when given, replaces the sprite (the Gigantamax form, or
## the normal one when it ends). Starting recalls the Pokémon into its Ball and brings it out
## giant; `dynamax_settle` brings the light back, after the message, and leaves the aura until the
## Dynamax ends. `between` is awaited once the Pokémon is in its Ball, before the Ball is thrown (a
## trainer coming back to throw it, `TBattlePresenter.foe_comeback`); when it returns true it threw
## the Ball itself (`dynamax_ball`) and the effect only opens it (`TBattleDynamaxEffect.ball_thrown`).
func dynamax(slot: TBattleSlot, on: bool, sheet: TSpeciesSheet = null, tint: Color = Color.WHITE, gigantamax: bool = false, between: Callable = Callable()) -> void:
	effect_started.emit(&"dynamax" if on else &"dynamax_end", slot)
	var resize: Callable = func() -> void:
		slot.size_factor = dynamax_scale if on else 1.0
		slot.giant = on
		slot.body_tint = dynamax_tint if on else Color.WHITE
		if sheet != null:
			slot.set_sheet(sheet, tint)
		if on:
			fit_giant(slot, true)
	var running: TBattleDynamaxEffect = _dynamax_effect_of(slot)
	_dynamax_effects.erase(slot)
	var alive: bool = running != null and not running.is_queued_for_deletion()
	if on and _can_play(slot, dynamax_scene):
		if alive:
			running.queue_free()
		var effect: TBattleDynamaxEffect = dynamax_scene.instantiate() as TBattleDynamaxEffect
		slot.get_parent().add_child(effect)
		effect.setup(slot, speed, gigantamax)
		_dynamax_effects[slot] = effect
		await effect.begin()
		if between.is_valid():
			var threw: Variant = await between.call()
			effect.ball_thrown = threw is bool and bool(threw)
		await effect.burst(resize)
		return
	if not on and alive and _can_play(slot, dynamax_scene):
		await running.shrink(resize)
		return
	if alive:
		running.queue_free()
	resize.call()
	var sprite: Sprite2D = slot.sprite
	if sprite == null or not sprite.visible:
		return
	var tween: Tween = _tween()
	tween.tween_property(sprite, "modulate", dynamax_flash, 0.15)
	tween.parallel().tween_property(sprite, "scale", slot.full_scale(), pulse_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "modulate", slot.body_tint, 0.25)
	await _play(tween)


## A Pokémon that comes out already Dynamaxed (a raid's foe): giant at once, `sheet` (its Gigantamax
## form) when given, and the aura of `dynamax_scene` without its transition.
func dynamax_at_once(slot: TBattleSlot, sheet: TSpeciesSheet = null, tint: Color = Color.WHITE, gigantamax: bool = false) -> void:
	make_giant(slot, sheet, tint)
	if slot.sprite != null:
		slot.sprite.modulate = slot.body_tint
	giant_aura(slot, gigantamax)


## Gives `slot` the giant's size and colours (and `sheet`, the Gigantamax form, when given) without
## showing anything.
func make_giant(slot: TBattleSlot, sheet: TSpeciesSheet = null, tint: Color = Color.WHITE) -> void:
	slot.size_factor = dynamax_scale
	slot.giant = true
	slot.body_tint = dynamax_tint
	if sheet != null:
		slot.set_sheet(sheet, tint)
	var running: TBattleDynamaxEffect = _dynamax_effect_of(slot)
	if running != null:
		running.queue_free()
	_dynamax_effects.erase(slot)
	fit_giant(slot)


## The aura of `dynamax_scene` on a giant already shown (`TBattleDynamaxEffect.appear_giant`).
func giant_aura(slot: TBattleSlot, gigantamax: bool = false) -> void:
	if dynamax_scene == null or speed <= 0.0 or not slot.get_parent() is Node2D:
		return
	var effect: TBattleDynamaxEffect = dynamax_scene.instantiate() as TBattleDynamaxEffect
	slot.get_parent().add_child(effect)
	effect.setup(slot, speed, gigantamax)
	_dynamax_effects[slot] = effect
	effect.appear_giant()


## Lowers a giant's `size_factor` so its top stays under `dynamax_top_margin` (its feet stay
## where they are) and puts the sprite at that size: on the screen (`on_screen`) or on the stage.
func fit_giant(slot: TBattleSlot, on_screen: bool = false) -> void:
	var sprite: Sprite2D = slot.sprite
	if sprite == null:
		return
	sprite.scale = slot.full_scale()
	var space: Node2D = slot.get_parent() as Node2D
	if dynamax_top_margin < 0.0 or space == null or not slot.giant:
		return
	var shown: Rect2 = slot.visible_rect()
	if shown.size.y <= 0.0:
		return
	var box: Rect2 = sprite.get_canvas_transform() * shown if on_screen else space.get_global_transform().affine_inverse() * shown
	if box.position.y >= dynamax_top_margin:
		return
	var feet: float = box.end.y
	var fit: float = slot.size_factor * (feet - dynamax_top_margin) / maxf(1.0, feet - box.position.y)
	slot.size_factor = clampf(fit, minf(giant_min, slot.size_factor), slot.size_factor)
	sprite.scale = slot.full_scale()


## The Dynamax effect playing or staying on `slot` (null when none or when it freed itself).
func _dynamax_effect_of(slot: TBattleSlot) -> TBattleDynamaxEffect:
	var found: Variant = _dynamax_effects.get(slot)
	if found == null or not is_instance_valid(found):
		_dynamax_effects.erase(slot)
		return null
	return found as TBattleDynamaxEffect


func dynamax_settle(slot: TBattleSlot) -> void:
	var effect: TBattleDynamaxEffect = _dynamax_effect_of(slot)
	if effect != null and effect.phase() == TBattleDynamaxEffect.PHASE_GIANT:
		await effect.settle()


func _can_play(slot: TBattleSlot, scene: PackedScene) -> bool:
	return scene != null and speed > 0.0 and slot.sprite != null and slot.sprite.visible and slot.get_parent() is Node2D


## A weather starts (or goes on, `upkeep`): as in B2W2, only the start has an animation, played
## on `space` (the layout shown) before the message.
func weather(weather_id: String, _upkeep: bool, space: Node2D = null) -> void:
	effect_started.emit(&"weather", null)
	if space == null or speed <= 0.0:
		return
	var effect_id: String = weather_effects.get(weather_id, "")
	if effect_id.is_empty() or not TBw2EffectPlayer.has_effect(effect_id):
		return
	var player: TBw2EffectPlayer = TBw2EffectPlayer.new()
	player.name = "Weather_" + effect_id
	player.center = weather_center
	player.px_per_unit = weather_px_per_unit
	space.add_child(player)
	player.setup(effect_id, speed)
	if not player.is_done():
		await player.finished


## A field effect starts or ends. Starting plays its scene on `space` (the layout shown); a
## persistent one (a terrain) stays until it ends or another of its group replaces it.
func field(effect_id: String, started: bool, space: Node2D = null) -> void:
	effect_started.emit(&"field", null)
	if not started:
		var ending: TBattleFieldEffect = _field_effects.get(effect_id)
		_field_effects.erase(effect_id)
		if ending != null and is_instance_valid(ending) and not ending.is_queued_for_deletion():
			if speed > 0.0:
				@warning_ignore("redundant_await")
				await ending.stop()
			else:
				ending.queue_free()
		return
	var scene: PackedScene = field_scenes.get(effect_id)
	if scene == null or space == null or speed <= 0.0:
		return
	var effect: TBattleFieldEffect = scene.instantiate() as TBattleFieldEffect
	for id: String in _field_effects.keys():
		var other: TBattleFieldEffect = _field_effects[id]
		var same: bool = id == effect_id or (other != null and is_instance_valid(other) and other.group != &"" and other.group == effect.group)
		if other == null or not is_instance_valid(other) or same:
			if other != null and is_instance_valid(other):
				other.queue_free()
			_field_effects.erase(id)
	space.add_child(effect)
	effect.setup(speed)
	if effect.persistent:
		_field_effects[effect_id] = effect
	@warning_ignore("redundant_await")
	await effect.start()


func field_effect(effect_id: String) -> TBattleFieldEffect:
	var effect: TBattleFieldEffect = _field_effects.get(effect_id)
	return effect if effect != null and is_instance_valid(effect) else null


func _pulse(slot: TBattleSlot, tint: Color) -> void:
	var sprite: Sprite2D = slot.sprite
	if sprite == null or not sprite.visible:
		return
	var rest: Vector2 = slot.full_scale()
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "modulate", tint, pulse_time * 0.5)
	tween.tween_property(sprite, "scale", rest * 1.15, pulse_time * 0.5)
	tween.chain().tween_property(sprite, "modulate", slot.body_tint, pulse_time * 0.5)
	tween.tween_property(sprite, "scale", rest, pulse_time * 0.5)
	await _play(tween)


func _flash(slot: TBattleSlot, tint: Color) -> void:
	var sprite: Sprite2D = slot.sprite
	if sprite == null or not sprite.visible:
		return
	var tween: Tween = _tween()
	tween.tween_property(sprite, "modulate", tint, pulse_time * 0.3)
	tween.tween_property(sprite, "modulate", slot.body_tint, pulse_time * 0.3)
	await _play(tween)


func _sound(stream: AudioStream) -> void:
	if speed > 0.0:
		TAudio.play_ui(stream)


func _tween() -> Tween:
	var tween: Tween = create_tween()
	if speed > 0.0:
		tween.set_speed_scale(speed)
	return tween


func _play(tween: Tween) -> void:
	if speed <= 0.0:
		tween.custom_step(3600.0)
		return
	await tween.finished
