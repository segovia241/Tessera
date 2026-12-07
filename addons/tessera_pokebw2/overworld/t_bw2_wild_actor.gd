@warning_ignore("missing_tool")
class_name TBw2WildActor
extends TesseraActor
## A wild Pokémon out on the map (`TBw2WildOverworld`): the Pokémon it is, the encounter kind it came
## from, how it moves (`TBw2WildProfile.Locomotion`) and the sheet state it draws with, and when it
## came out. How it is drawn follows how it moves: a flier high above its shadow, gently bobbing, over
## the treetops, its wings always beating (moving or not); a floater a little above it; a surfer in
## the water with its own `surf` sheet (no Surf mount under it, no shadow): sunk `SINK` pixels, the rows under the waterline not drawn
## (`wild_in_water.gdshader`), a lighter line where the water laps at it and rings of ripples around
## it (`TBw2WaterRing`), bobbing. Marks over it
## (`TBw2WildEmote`): balloons from the emote sheet ("…" while asleep), and a shiny one's sparkle now
## and then.

const FLY_HEIGHT: int = 14
const FLOAT_HEIGHT: int = 5
const BOB_MS: float = 900.0
const FLY_Z: int = 2
## Ticks per frame of a flier's wingbeat, which never stops while it flies (`flap_ticks`).
const FLAP_TICKS: int = 8
## Pixels a Pokémon in the water sinks under the waterline.
const SINK: int = 5
const IN_WATER_SHADER: Shader = preload("res://addons/tessera_pokebw2/overworld/wild_in_water.gdshader")

var pokemon: TPokemon = null
var kind: StringName = &""
var locomotion: TBw2WildProfile.Locomotion = TBw2WildProfile.Locomotion.WALK
var state: TBw2OverworldArt.State = TBw2OverworldArt.State.WALK
var born_tick: int = 0
var _sleep_mark: TBw2WildEmote = null
var _balloon: TBw2WildEmote = null
var _sparkle_at: int = 0
var _in_water: ShaderMaterial = null
var _ring: TBw2WaterRing = null
var _measured: Dictionary[Texture2D, Vector2i] = {}

## How high marks sit over the frame (Pokémon fill the lower part of their frames).
const MARK_HEIGHT: float = 0.8
## Milliseconds between a shiny Pokémon's sparkles.
const SPARKLE_MS: int = 2600


## Shows a balloon over the Pokémon (`TBw2WildEmote`: "!", angry, "?", worried, "…" while it
## sleeps) or a shiny one's sparkle. A new balloon takes the place of the one still showing.
func show_emote(p_kind: TBw2WildEmote.Kind) -> TBw2WildEmote:
	if p_kind == TBw2WildEmote.Kind.SLEEP and is_instance_valid(_sleep_mark):
		return _sleep_mark
	var balloon: bool = p_kind != TBw2WildEmote.Kind.SLEEP and p_kind != TBw2WildEmote.Kind.SPARKLE
	if balloon and is_instance_valid(_balloon):
		_balloon.queue_free()
	var emote: TBw2WildEmote = TBw2WildEmote.make(p_kind)
	if balloon:
		_balloon = emote
	add_child(emote)
	emote.position = Vector2(0, -_frame_height() * MARK_HEIGHT - lift_pixels())
	if p_kind == TBw2WildEmote.Kind.SPARKLE:
		emote.position = Vector2(0, -_frame_height() / 2.5 - lift_pixels())

	if p_kind == TBw2WildEmote.Kind.SLEEP:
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
	shadow = value != TBw2WildProfile.Locomotion.SURF
	flap_ticks = FLAP_TICKS if value == TBw2WildProfile.Locomotion.FLY else 0


## The pixels the Pokémon is drawn above its cell now (flying, floating, bobbing on water).
func lift_pixels() -> int:
	var bob: float = sin(Time.get_ticks_msec() / BOB_MS * TAU)
	match locomotion:
		TBw2WildProfile.Locomotion.FLY:
			return FLY_HEIGHT + roundi(bob * 2.0)
		TBw2WildProfile.Locomotion.FLOAT:
			return FLOAT_HEIGHT + roundi(bob * 1.5)
		TBw2WildProfile.Locomotion.SURF:
			return roundi(bob)
	return 0


## Only a Pokémon that walks sinks into soft ground (`TSoftGround`): not one that flies, floats or swims.
func sinks_in_ground() -> bool:
	return locomotion == TBw2WildProfile.Locomotion.WALK


## Draws it in the water (sunk, cut at the waterline, with ripples) or as it was.
func _show_in_water(wanted: bool) -> void:
	if not wanted or _sprite.texture == null:
		if _sprite.material == _in_water and _in_water != null:
			_sprite.material = null
		if _ring != null:
			_ring.visible = false
		return
	if _in_water == null:
		_in_water = ShaderMaterial.new()
		_in_water.shader = IN_WATER_SHADER
	if _ring == null:
		_ring = TBw2WaterRing.new()
		add_child(_ring)
		move_child(_ring, 0)
	_sprite.material = _in_water
	var frame_height: float = _sprite.texture.get_height() / float(maxi(1, _sprite.vframes))
	var bob: int = lift_pixels()
	var size: Vector2i = measure(_sprite.texture, _sprite.hframes, _sprite.vframes)
	_sprite.position.y += SINK
	var line: float = float(size.y + 1 - SINK + bob)
	_in_water.set_shader_parameter(&"rows", float(maxi(1, _sprite.vframes)))
	_in_water.set_shader_parameter(&"frame_height", frame_height)
	_in_water.set_shader_parameter(&"waterline", line)
	_ring.visible = true
	_ring.position = Vector2(0, _sprite.position.y + line - 1.0)
	_ring.radius = maxf(5.0, size.x * 0.5)


## The widest row of the Pokémon in its first frame (x) and the lowest row with a drawn pixel in any
## frame (y, from the frame's top), measured once per sheet.
func measure(picture: Texture2D, columns: int, rows: int) -> Vector2i:
	if _measured.has(picture):
		return _measured[picture]
	var width: int = int(picture.get_width() / float(maxi(1, columns)))
	var height: int = int(picture.get_height() / float(maxi(1, rows)))
	var found: Vector2i = Vector2i(16, height - 1)
	var image: Image = picture.get_image()
	if image != null:
		if image.is_compressed():
			image.decompress()
		found = Vector2i.ZERO
		for y: int in image.get_height():
			var first: int = -1
			var last: int = -1
			for x: int in image.get_width():
				if image.get_pixel(x, y).a > 0.1:
					found.y = maxi(found.y, y % height)
					if y < height and x < width:
						if first < 0:
							first = x
						last = x
			if first >= 0:
				found.x = maxi(found.x, last - first + 1)
	_measured[picture] = found
	return found


## Wild Pokémon surf on their own (their `surf` sheet): no Surf mount under them, no rider's bob.
func _update_surf() -> void:
	_riding = false


func sync_view() -> void:
	super()
	if _sprite == null or actor == null:
		return
	_sprite.position.y -= lift_pixels()
	_show_in_water(locomotion == TBw2WildProfile.Locomotion.SURF)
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
