class_name TBw2WildActor
extends TesseraActor
## A wild Pokémon out on the map (`TBw2WildOverworld`): the Pokémon it is, the encounter kind it came
## from, how it moves (`TBw2WildProfile.Locomotion`) and the sheet state it draws with, and when it
## came out. How it is drawn follows how it moves: a flier high above its shadow, gently bobbing, over
## the treetops; a floater a little above it; a swimmer bobbing on the water; a diver only as a dark
## shadow under the surface (or its `dive` sheet, faded, when it has one). Marks over it
## (`TBw2WildEmote`): "!", a sweat drop, "Z" while asleep, and a shiny one's sparkle now and then.

const FLY_HEIGHT: int = 14
const FLOAT_HEIGHT: int = 5
const BOB_MS: float = 900.0
const FLY_Z: int = 2
const DIVE_SHADOW: Color = Color(0.02, 0.06, 0.15, 0.5)
const DIVE_SHADOW_SCALE: Vector2 = Vector2(1.7, 1.4)
const DIVE_SHEET_ALPHA: float = 0.6

var pokemon: TPokemon = null
var kind: StringName = &""
var locomotion: TBw2WildProfile.Locomotion = TBw2WildProfile.Locomotion.WALK
var state: TBw2OverworldArt.State = TBw2OverworldArt.State.WALK
var born_tick: int = 0
var _dive_sheet: bool = false
var _sleep_mark: TBw2WildEmote = null
var _sparkle_at: int = 0

## How high marks sit over the frame (Pokémon fill the lower part of their frames).
const MARK_HEIGHT: float = 0.8
## Milliseconds between a shiny Pokémon's sparkles.
const SPARKLE_MS: int = 2600


## Shows a mark over the Pokémon ("!", a sweat drop, "Z" while it sleeps, a sparkle).
func show_emote(kind: TBw2WildEmote.Kind) -> TBw2WildEmote:
	if kind == TBw2WildEmote.Kind.SLEEP and is_instance_valid(_sleep_mark):
		return _sleep_mark
	var emote: TBw2WildEmote = TBw2WildEmote.make(kind)
	add_child(emote)
	emote.position = Vector2(0, -_frame_height() * MARK_HEIGHT - lift_pixels())
	if kind == TBw2WildEmote.Kind.SPARKLE:
		emote.position = Vector2(0, -_frame_height() / 2.5 - lift_pixels())
	elif kind == TBw2WildEmote.Kind.SLEEP:
		emote.position = Vector2(2, -_frame_height() * 0.5)
	if kind == TBw2WildEmote.Kind.SLEEP:
		_sleep_mark = emote
	return emote


## Wakes it: the "Z" goes.
func wake() -> void:
	if is_instance_valid(_sleep_mark):
		_sleep_mark.queue_free()
	_sleep_mark = null


func is_asleep() -> bool:
	return is_instance_valid(_sleep_mark)


func _frame_height() -> float:
	return sheet.get_height() / 4.0 if sheet != null else 16.0


## Sets how the Pokémon moves and the sheet state it draws with.
func set_locomotion(value: TBw2WildProfile.Locomotion) -> void:
	locomotion = value
	state = TBw2WildProfile.art_state(pokemon.species, value) if pokemon != null else TBw2OverworldArt.State.WALK
	_dive_sheet = value == TBw2WildProfile.Locomotion.DIVE and pokemon != null and TBw2OverworldArt.has_state(pokemon.species, TBw2OverworldArt.State.DIVE)
	shadow = value != TBw2WildProfile.Locomotion.SWIM


## The pixels the Pokémon is drawn above its cell now (flying, floating, bobbing on water).
func lift_pixels() -> int:
	var bob: float = sin(Time.get_ticks_msec() / BOB_MS * TAU)
	match locomotion:
		TBw2WildProfile.Locomotion.FLY:
			return FLY_HEIGHT + roundi(bob * 2.0)
		TBw2WildProfile.Locomotion.FLOAT:
			return FLOAT_HEIGHT + roundi(bob * 1.5)
		TBw2WildProfile.Locomotion.SWIM:
			return roundi(bob)
	return 0


## Wild Pokémon in water swim on their own: no Surf mount under them, no rider's bob.
func _update_surf() -> void:
	_riding = false


func sync_view() -> void:
	super()
	if _sprite == null or actor == null:
		return
	_sprite.position.y -= lift_pixels()
	if pokemon != null and pokemon.shiny and Time.get_ticks_msec() >= _sparkle_at:
		_sparkle_at = Time.get_ticks_msec() + SPARKLE_MS
		show_emote(TBw2WildEmote.Kind.SPARKLE)
	_sprite.visible = true
	_sprite.modulate = Color.WHITE
	_shadow.modulate = Color.WHITE
	_shadow.scale = Vector2.ONE
	match locomotion:
		TBw2WildProfile.Locomotion.FLY:
			_shadow.visible = _sprite.texture != null
			z_index = maxi(z_index, FLY_Z)
		TBw2WildProfile.Locomotion.FLOAT:
			_shadow.visible = _sprite.texture != null
		TBw2WildProfile.Locomotion.DIVE:
			if _dive_sheet:
				_sprite.modulate = Color(1, 1, 1, DIVE_SHEET_ALPHA)
				_shadow.visible = false
			else:
				_sprite.visible = false
				_shadow.visible = _shadow.texture != null
				_shadow.modulate = DIVE_SHADOW
				_shadow.scale = DIVE_SHADOW_SCALE
