class_name TBw2FieldMoveCutIn
extends Control
## The cut-in shown when a Pokémon uses a move on the map (B2W2's `PlayHMCutInEffect`,
## `EventFieldEffect_CreatePokeSprite` in `src/ov036/fld3d_ci.c`). As in B2W2 the screen fades out to
## white and back in, then the Pokémon's front sprite plays its part and its cry sounds on the fifth
## field frame of it; when it is over the cut-in is gone at once, with no fade. B2W2 draws that part
## with 3D models whose animation is not extracted, so here it is a band across the screen: it opens,
## the Pokémon slides in from the right, stays and leaves to the left as the band closes. Everything
## runs on physics ticks (60 per second); the scene is the design and every node is exported.

signal finished

enum Phase { IDLE, FLASH_OUT, FLASH_IN, ENTER, HOLD, LEAVE, DONE }

## Covers the whole screen for the white fade.
@export var flash: ColorRect
## Darkens the map behind the band.
@export var dim: ColorRect
## The band across the screen; its height opens from 0 to `band_height` around `band_center`.
@export var band: Control
## The Pokémon's picture (front sprite); its x goes from `enter_from` to `rest_x` to `leave_to`.
@export var picture: TPokemonPicture
## Plays the cry.
@export var cry_player: AudioStreamPlayer

@export_group("Timing")
## Ticks of the fade out to white and of the fade back in (B2W2: 16 levels in 4 steps every 2 frames).
@export var flash_out_ticks: int = 8
@export var flash_in_ticks: int = 8
@export var enter_ticks: int = 15
@export var hold_ticks: int = 54
@export var leave_ticks: int = 15
## Ticks after the fade in when the cry starts (B2W2: the fifth update of the effect).
@export var cry_tick: int = 10
## Ticks the cry plays at full volume before it fades out over `cry_fade_ticks` and stops (B2W2: 30
## field frames, then 16 volume levels a frame from 64).
@export var cry_hold_ticks: int = 60
@export var cry_fade_ticks: int = 8

@export_group("Layout")
@export var band_center: float = 180.0
@export var band_height: float = 176.0
@export var dim_alpha: float = 0.35
@export var enter_from: float = 760.0
@export var rest_x: float = 224.0
@export var leave_to: float = -312.0

@export_group("Cry")
## Folders with one cry per species id (`<dir>/<id>.ogg` or `.wav`), tried in order.
@export var cry_dirs: PackedStringArray = PackedStringArray(["res://assets/pokemon/cries", "res://assets/bw2/cries", "res://addons/tessera_pokebw2/art/pokemon/cries"])

var phase: Phase = Phase.IDLE
var phase_tick: int = 0
var ticks: int = 0
var cry_played: bool = false
var species: String = ""

var _pokemon: TPokemon


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply()


## Starts the cut-in with `pokemon` (null: the band alone). `finished` is emitted when it is over.
func play(pokemon: TPokemon) -> void:
	_pokemon = pokemon
	species = pokemon.species if pokemon != null else ""
	if picture != null:
		if pokemon != null:
			picture.show_pokemon(pokemon)
		else:
			picture.clear()
	cry_played = false
	ticks = 0
	_set_phase(Phase.FLASH_OUT)
	_apply()


func is_playing() -> bool:
	return phase != Phase.IDLE and phase != Phase.DONE


## Ticks the whole cut-in lasts.
func total_ticks() -> int:
	return flash_out_ticks + flash_in_ticks + enter_ticks + hold_ticks + leave_ticks


func _physics_process(_delta: float) -> void:
	if is_playing():
		step()


## Advances one tick.
func step() -> void:
	if not is_playing():
		return
	ticks += 1
	phase_tick += 1
	var since_scene: int = ticks - flash_out_ticks - flash_in_ticks
	if not cry_played and since_scene >= cry_tick:
		cry_played = true
		_play_cry()
	_fade_cry(since_scene - cry_tick - cry_hold_ticks)
	if phase_tick >= _phase_length(phase):
		_set_phase((phase + 1) as Phase)
		while is_playing() and _phase_length(phase) <= 0:
			_set_phase((phase + 1) as Phase)
	_apply()
	if phase == Phase.DONE:
		finished.emit()


func _phase_length(p: Phase) -> int:
	match p:
		Phase.FLASH_OUT:
			return flash_out_ticks
		Phase.FLASH_IN:
			return flash_in_ticks
		Phase.ENTER:
			return enter_ticks
		Phase.HOLD:
			return hold_ticks
		Phase.LEAVE:
			return leave_ticks
	return 0


func _set_phase(p: Phase) -> void:
	phase = p
	phase_tick = 0


func _progress() -> float:
	var length: int = _phase_length(phase)
	return 1.0 if length <= 0 else clampf(float(phase_tick) / float(length), 0.0, 1.0)


func _apply() -> void:
	var t: float = _progress()
	var white: float = 0.0
	var open: float = 0.0
	var x: float = enter_from
	match phase:
		Phase.FLASH_OUT:
			white = t
		Phase.FLASH_IN:
			white = 1.0 - t
		Phase.ENTER:
			open = t
			x = lerpf(enter_from, rest_x, 1.0 - (1.0 - t) * (1.0 - t))
		Phase.HOLD:
			open = 1.0
			x = rest_x
		Phase.LEAVE:
			open = 1.0 - t
			x = lerpf(rest_x, leave_to, t * t)
	var scene: bool = phase == Phase.FLASH_IN or phase == Phase.ENTER or phase == Phase.HOLD or phase == Phase.LEAVE
	if flash != null:
		flash.visible = white > 0.0
		flash.color.a = white
	if dim != null:
		dim.visible = scene
		dim.color.a = dim_alpha * open
	if band != null:
		var height: float = roundf(band_height * open)
		band.visible = scene and height > 0.0
		band.position.y = roundf(band_center - height / 2.0)
		band.size.y = height
	if picture != null:
		picture.visible = scene and (phase == Phase.ENTER or phase == Phase.HOLD or phase == Phase.LEAVE)
		picture.position.x = roundf(x)


func _play_cry() -> void:
	if cry_player == null or species.is_empty():
		return
	var stream: AudioStream = cry_stream(species)
	if stream == null:
		return
	cry_player.stream = stream
	cry_player.volume_db = 0.0
	cry_player.play()


func _fade_cry(fading: int) -> void:
	if cry_player == null or not cry_played or fading < 0 or not cry_player.playing:
		return
	if fading >= cry_fade_ticks:
		cry_player.stop()
		return
	cry_player.volume_db = linear_to_db(1.0 - float(fading) / float(maxi(cry_fade_ticks, 1)))


## The cry of a species from `cry_dirs`, or null.
func cry_stream(species_name: String) -> AudioStream:
	var id: String = TSpeciesSheets.sprite_id(species_name)
	for dir: String in cry_dirs:
		for extension: String in ["ogg", "wav", "mp3"]:
			var path: String = dir.path_join(id + "." + extension)
			if ResourceLoader.exists(path):
				return load(path) as AudioStream
	return null
