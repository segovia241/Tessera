class_name TBw2EvolutionScreen
extends TGameScreen
## B2W2's evolution scene (`shinka_demo.c`, `shinka_demo_view.c`, `shinka_demo_effect.c`), frame by
## frame at 60 a second, drawn on the DS's 256x192 top screen scaled to the screen's height:
##
## 1. From black, six black curtains part into the bars above and below the backdrop (the
##    scene's cell animations, `art/evolution/curtains.json`); "What? X is evolving!".
## 2. Its cry, the evolution music; the Pokémon turns white (16 frames), breaks into its 18 by 18
##    pieces (`TBw2EvolutionPieces`) that take their colors back (31 frames), fly up into a spinning
##    helix, turn white, swap for the new form's two a frame and fly back. Sparkles play from the
##    start (`TBw2EvolutionParticles`); when the pieces are home, light columns grow (the effect's
##    3D model: forward at 5 frames a step, held 3, back at 2), the new form shows white over them
##    and fades in (32 frames), then cries.
## 3. "Congratulations! Your X evolved into Y!" with the fanfare; the moves it learns at its level
##    go through `TBw2MoveLearning` (forgetting one when it knows four).
##
## B while the pieces fly (and the evolution can be stopped) stops it: the sparkles stop, the pieces
## come back and the old form shows again, "Huh? X stopped evolving!". Built in code and put on the
## screens' stack, so the message box shows over it.
@warning_ignore_start("integer_division")

const FPS: float = 60.0
const MUSIC_FADE_FRAMES: float = 30.0
const STAGE: Vector2 = Vector2(256.0, 192.0)
const BAR_HEIGHT: float = 24.0
const ART: String = "res://addons/tessera_pokebw2/art/evolution/"
const SPRITE_PROVIDER: String = "res://addons/tessera_pokebw2/battle/scene/sprite_provider.tres"
const MUSIC: String = ART + "evolution.ogg"
## The backdrop behind the Pokémon: Pokémon Essentials' evolution background (512x384, the DS top
## screen at twice its size), covering the screen.
const BACKGROUND: String = ART + "background.png"
const FANFARE: String = ART + "evolution_success.ogg"
const BACKDROP: Color = Color.WHITE
const CURTAIN_FRAMES: int = 130
const START_WAIT: int = 5
const FADE_FRAMES: int = 16
const WHITEN_STEPS: int = 16
const PIECES_WAIT: int = 8
const RETURNED_WAIT: int = 30
const CRY_WAIT: int = 30
const MODEL_FRAMES: float = 101.0
const MODEL_FORWARD: float = 5.0
const MODEL_BACK: float = 2.0
const MODEL_HOLD: int = 3
const CANCEL_STOP: int = 30
const FX: float = 4096.0

## How many scene frames run per real frame's worth of time; tests speed it up.
static var time_scale: float = 1.0

enum View { WHITEN, WAIT_PIECES, SHOW_PIECES, WAIT_UNWHITE, MOVE, WAIT_RETURNED, CANCELLED, WAIT_REVEAL,
	WAIT_FADE_IN, FADE_IN, WAIT_CRY, CRY, CRY_END, DONE }
enum Glow { IDLE, FORWARD, HOLD, BACK, DONE }

var pokemon: TPokemon = null
var into: String = ""
var can_cancel: bool = true
var evolved: bool = false
var cancelled: bool = false

var _old: Texture2D = null
var _new: Texture2D = null
var _old_white: Texture2D = null
var _new_white: Texture2D = null
var _curtain: Texture2D = null
var _curtains: Array = []
var _glow: Texture2D = null
var _background: Texture2D = null
var _pieces: TBw2EvolutionPieces = null
var _particles: TBw2EvolutionParticles = null
var _view: View = View.WHITEN
var _view_frame: int = 0
var _evolving: bool = false
var _sprite_visible: bool = true
var _sprite_new: bool = false
var _sprite_white: float = 0.0
var _black: float = 1.0
var _veil: float = -1.0
var _curtain_frame: int = -1
var _glow_state: Glow = Glow.IDLE
var _glow_frame: float = 0.0
var _glow_hold: int = 0
var _reveal_asked: bool = false
var _fade_in_asked: bool = false
var _returned: bool = false
var _b_pressed: bool = false
var _accumulator: float = 0.0
var _player: AudioStreamPlayer = null
var _music_before: AudioStream = null


## Plays the evolution of `who` into `target`. True when it evolved (B can stop it, unless
## `can_stop` is false: evolution items and trades).
static func play(tree: SceneTree, who: TPokemon, target: String, can_stop: bool = true) -> bool:
	var screen: TBw2EvolutionScreen = TBw2EvolutionScreen.new()
	screen.pokemon = who
	screen.into = target
	screen.can_cancel = can_stop
	screen.opaque = false
	screen.close_on_cancel = false
	TGameScreens.push(tree, screen, &"bw2_evolution")
	await screen.run()
	return screen.evolved


func _opened() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_pieces = TBw2EvolutionPieces.new()
	_particles = TBw2EvolutionParticles.new(hash(pokemon.species + into))
	_curtain = load(ART + "curtain.png") as Texture2D
	_glow = load(ART + "glow_01.png") as Texture2D
	_background = load(BACKGROUND) as Texture2D if ResourceLoader.exists(BACKGROUND) else null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ART + "curtains.json")) if FileAccess.file_exists(ART + "curtains.json") else null
	if parsed is Dictionary:
		_curtains = (parsed as Dictionary).get("sequences", [])
	var provider: TBattleSpriteProvider = load(SPRITE_PROVIDER) as TBattleSpriteProvider
	if provider != null:
		_old = _frame(provider, pokemon.species)
		_new = _frame(provider, into)
	_old_white = _whitened(_old)
	_new_white = _whitened(_new)
	_player = AudioStreamPlayer.new()
	_player.bus = TAudio.MUSIC
	add_child(_player)


## The Pokémon's front sprite on a 96x96 canvas, as the scene's sprites: the first frame of its
## sheet (or its still), centred, its feet at the bottom.
func _frame(provider: TBattleSpriteProvider, species: String) -> Texture2D:
	var sheet: TSpeciesSheet = provider.sheet(species, false, pokemon.shiny, pokemon.gender == "F")
	if sheet == null or sheet.texture == null:
		return null
	var image: Image = sheet.texture.get_image()
	if image == null:
		return sheet.texture
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var cell: Rect2i = Rect2i(sheet.frame_rect(0)) if sheet.animated else Rect2i(Vector2i.ZERO, image.get_size())
	var cut: Image = image.get_region(cell)
	var tint: Color = provider.tint(BattleUtils.to_id(species), sheet.texture) if provider.is_placeholder(sheet.texture) else Color.WHITE
	if cut.get_width() > TBw2EvolutionPieces.SPRITE_PIXELS or cut.get_height() > TBw2EvolutionPieces.SPRITE_PIXELS:
		var used: Rect2i = cut.get_used_rect()
		var side: int = TBw2EvolutionPieces.SPRITE_PIXELS
		var from: Vector2i = Vector2i(used.get_center().x - side / 2, used.end.y - side)
		from = from.clamp(Vector2i.ZERO, (cut.get_size() - Vector2i(side, side)).max(Vector2i.ZERO))
		cut = cut.get_region(Rect2i(from, Vector2i(side, side).min(cut.get_size())))
	var canvas: Image = Image.create_empty(TBw2EvolutionPieces.SPRITE_PIXELS, TBw2EvolutionPieces.SPRITE_PIXELS, false, Image.FORMAT_RGBA8)
	var at: Vector2i = Vector2i((canvas.get_width() - cut.get_width()) / 2, canvas.get_height() - cut.get_height())
	canvas.blit_rect(cut, Rect2i(Vector2i.ZERO, cut.get_size()), at)
	if tint != Color.WHITE:
		for y: int in canvas.get_height():
			for x: int in canvas.get_width():
				canvas.set_pixel(x, y, canvas.get_pixel(x, y) * tint)
	return ImageTexture.create_from_image(canvas)


static func _whitened(texture: Texture2D) -> Texture2D:
	if texture == null:
		return null
	var image: Image = texture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var a: float = image.get_pixel(x, y).a
			image.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(image)


func run() -> void:
	var tree: SceneTree = get_tree()
	var old_name: String = pokemon.display_name()
	_music_before = TMapMusic.current()
	_fade_music_out()
	_veil = 0.0
	await _until(func() -> bool:
		_veil = minf(1.0, _veil + 1.0 / FADE_FRAMES)
		return _veil >= 1.0)
	_cover_below(true)
	_veil = -1.0
	await _frames(maxi(START_WAIT, int(MUSIC_FADE_FRAMES) - FADE_FRAMES))
	_curtain_frame = 0
	await _until(func() -> bool:
		_black = maxf(0.0, _black - 1.0 / FADE_FRAMES)
		return _black <= 0.0)
	await _until(func() -> bool: return _curtain_frame >= CURTAIN_FRAMES)
	await TMessage.show(tree, tr(&"BW2_EVOLUTION_START").format({"pokemon": old_name}))
	TBw2Cries.play(pokemon.species)
	await _until(func() -> bool: return not TBw2Cries.is_playing())
	_play_music()
	_evolving = true
	_particles.start()
	await _until(func() -> bool: return _view == View.DONE)
	_evolving = false
	if cancelled:
		_stop_music()
		await TMessage.show(tree, tr(&"BW2_EVOLUTION_STOPPED").format({"pokemon": old_name}))
	else:
		var to_learn: PackedStringArray = TBw2Evolution.evolve(pokemon, into)
		evolved = true
		_play_fanfare()
		await TMessage.show(tree, tr(&"BW2_EVOLUTION_DONE").format({"pokemon": old_name, "species": pokemon.species_name()}))
		await _until(func() -> bool: return not _player.playing)
		for move: String in to_learn:
			await TBw2MoveLearning.learn(tree, pokemon, move)
		TParty.current().changed.emit()
	await _until(func() -> bool:
		_black = minf(1.0, _black + 1.0 / (FADE_FRAMES * 3))
		return _black >= 1.0)
	_stop_music()
	if _music_before != null:
		TMapMusic.play(tree, _music_before)
	_veil = 1.0
	_cover_below(false)
	await _until(func() -> bool:
		_veil = maxf(0.0, _veil - 1.0 / FADE_FRAMES)
		return _veil <= 0.0)
	close(evolved)


## The scene comes over what was on the screen with a fade to black and gives it back with a fade
## from black: while `_veil` is not negative only that black is drawn, over the screens below.
func _cover_below(on: bool) -> void:
	opaque = on
	TGameScreens._refresh_visibility()


## The music playing as the scene opens fades out over 30 frames and stops (`GFL_SndBGMFadeOut(30)`
## in evolution_demo.c); it is played again when the scene closes.
func _fade_music_out() -> void:
	var music: AudioStreamPlayer = get_tree().root.get_node_or_null(^"TesseraMapMusic") as AudioStreamPlayer
	if music != null and music.playing:
		var fade: Tween = create_tween()
		fade.tween_property(music, "volume_db", -60.0, MUSIC_FADE_FRAMES / FPS)
		await fade.finished
	TMapMusic.stop()


func _play_music() -> void:
	var stream: AudioStream = load(MUSIC) as AudioStream if ResourceLoader.exists(MUSIC) else null
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	if stream != null:
		TMapMusic.play(get_tree(), stream)


func _stop_music() -> void:
	TMapMusic.stop()


func _play_fanfare() -> void:
	TMapMusic.stop()
	var stream: AudioStream = load(FANFARE) as AudioStream if ResourceLoader.exists(FANFARE) else null
	if stream != null:
		_player.stream = stream
		_player.play()


## Waits `count` frames of the scene.
func _frames(count: int) -> void:
	var left: Array[int] = [count]
	await _until(func() -> bool:
		left[0] -= 1
		return left[0] <= 0)


## Runs `check` once a scene frame (60 a second) until it returns true.
func _until(check: Callable) -> void:
	var tree: SceneTree = get_tree()
	while true:
		await tree.process_frame
		_accumulator += get_process_delta_time() * time_scale
		var steps: int = 0
		while _accumulator >= 1.0 / FPS and steps < 4 * maxi(1, int(time_scale)):
			_accumulator -= 1.0 / FPS
			steps += 1
			_tick()
			if check.call():
				queue_redraw()
				return
		queue_redraw()


## One frame of everything that moves.
func _tick() -> void:
	if _curtain_frame >= 0 and _curtain_frame < CURTAIN_FRAMES:
		_curtain_frame += 1
	if _evolving:
		_tick_view()
		_tick_glow()
		_particles.step()
		if _b_pressed:
			_try_cancel()
	else:
		_b_pressed = false


## B stops the evolution, as `EvolutionDemoView_Cancel`: the pieces stop where they are, turn white
## and count as back as soon as they are white (`EvolutionDemoView_UpdatePieces`), so the old form
## shows again at once instead of after the whole flight. One press is enough whenever it comes while the Pokémon is evolving: it
## is kept until the pieces fly, which is when B2W2 lets the evolution stop
## (`EvolutionDemoView_Cancel`).
func _try_cancel() -> void:
	if not can_cancel or cancelled:
		_b_pressed = false
		return
	if not _pieces.is_moving():
		return
	_b_pressed = false
	cancelled = true
	_pieces.cancelled = true
	if _pieces.state != TBw2EvolutionPieces.State.WHITENING and _pieces.state != TBw2EvolutionPieces.State.WHITE_DONE:
		_pieces.state = TBw2EvolutionPieces.State.WHITENING
		_pieces.fade_step = 1
	_view = View.CANCELLED
	_particles.stop_in(CANCEL_STOP)
	_start_glow()


func _tick_view() -> void:
	match _view:
		View.WHITEN:
			_sprite_white = minf(1.0, _sprite_white + 1.0 / WHITEN_STEPS)
			if _sprite_white >= 1.0:
				_view = View.WAIT_PIECES
				_view_frame = 0
		View.WAIT_PIECES:
			if _view_frame >= PIECES_WAIT:
				_view = View.SHOW_PIECES
			else:
				_view_frame += 1
		View.SHOW_PIECES:
			_sprite_visible = false
			_pieces.unwhiten()
			_view = View.WAIT_UNWHITE
		View.WAIT_UNWHITE:
			_pieces.step(false)
			if _pieces.is_idle():
				_view = View.MOVE
		View.MOVE:
			_pieces.step(true)
			if _pieces.is_returned():
				_view = View.WAIT_RETURNED
				_view_frame = 0
		View.CANCELLED:
			_pieces.step(false)
			if _pieces.state == TBw2EvolutionPieces.State.WHITE_DONE:
				_pieces.state = TBw2EvolutionPieces.State.RETURNED
			if _pieces.is_returned():
				_view = View.WAIT_REVEAL
				_on_returned()
		View.WAIT_RETURNED:
			if _view_frame >= RETURNED_WAIT:
				_view = View.WAIT_REVEAL
				_on_returned()
			else:
				_view_frame += 1
		View.WAIT_REVEAL:
			if _reveal_asked:
				_sprite_new = not cancelled
				_sprite_visible = true
				_sprite_white = 1.0
				_view_frame = 0 if cancelled else CRY_WAIT
				_view = View.WAIT_FADE_IN
		View.WAIT_FADE_IN:
			if _fade_in_asked:
				_view = View.FADE_IN
		View.FADE_IN:
			_sprite_white = maxf(0.0, _sprite_white - 1.0 / (WHITEN_STEPS * 2))
			if _sprite_white <= 0.0:
				_view = View.WAIT_CRY
		View.WAIT_CRY:
			if _view_frame <= 0:
				_view = View.CRY
			else:
				_view_frame -= 1
		View.CRY:
			TBw2Cries.play(into if not cancelled else pokemon.species)
			_view = View.CRY_END
		View.CRY_END:
			if not TBw2Cries.is_playing():
				_view = View.DONE


func _on_returned() -> void:
	if not _returned:
		_returned = true
		_start_glow()


func _start_glow() -> void:
	if _glow_state == Glow.IDLE:
		_glow_state = Glow.FORWARD
		_glow_frame = 0.0


## The light columns (the effect's 3D model): forward to its last frame, held, then back.
func _tick_glow() -> void:
	match _glow_state:
		Glow.FORWARD:
			_glow_frame = minf(MODEL_FRAMES, _glow_frame + MODEL_FORWARD)
			if _glow_frame >= MODEL_FRAMES:
				_glow_state = Glow.HOLD
				_glow_hold = MODEL_HOLD
				_particles.stop_in(0)
		Glow.HOLD:
			_reveal_asked = true
			if _glow_hold <= 1:
				_fade_in_asked = true
			if _glow_hold == 0:
				_glow_state = Glow.BACK
			else:
				_glow_hold -= 1
		Glow.BACK:
			_fade_in_asked = true
			_glow_frame = maxf(0.0, _glow_frame - MODEL_BACK)
			if _glow_frame <= 0.0:
				_glow_state = Glow.DONE


func _action(action_name: StringName) -> bool:
	if action_name == &"cancel":
		_b_pressed = true
	return true


func _draw() -> void:
	if _veil >= 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, _veil))
		return
	var zoom: float = size.y / STAGE.y
	var origin: Vector2 = Vector2((size.x - STAGE.x * zoom) / 2.0, 0.0)
	draw_rect(Rect2(Vector2.ZERO, size), BACKDROP)
	if _background != null:
		var cover: float = maxf(size.x / _background.get_width(), size.y / _background.get_height())
		var shown: Vector2 = Vector2(_background.get_size()) * cover
		draw_texture_rect(_background, Rect2((size - shown) / 2.0, shown), false)
	if _sprite_visible:
		_draw_sprite(origin, zoom)
	else:
		_draw_pieces(origin, zoom)
	_draw_glow(origin, zoom)
	_particles.draw(self, origin, zoom)
	draw_rect(Rect2(0, 0, size.x, BAR_HEIGHT * zoom), Color.BLACK)
	draw_rect(Rect2(0, size.y - BAR_HEIGHT * zoom, size.x, BAR_HEIGHT * zoom), Color.BLACK)
	_draw_curtains(origin, zoom)
	if _black > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, _black))


func _draw_sprite(origin: Vector2, zoom: float) -> void:
	var texture: Texture2D = _new if _sprite_new else _old
	var white: Texture2D = _new_white if _sprite_new else _old_white
	if texture == null:
		return
	var centre: Vector3 = TBw2EvolutionPieces.project(Vector3.ZERO)
	var side: float = TBw2EvolutionPieces.SPRITE_WIDTH * centre.z * zoom
	var rect: Rect2 = Rect2(origin + Vector2(centre.x, centre.y) * zoom - Vector2(side, side) / 2.0, Vector2(side, side))
	draw_texture_rect(texture, rect, false)
	if _sprite_white > 0.0 and white != null:
		draw_texture_rect(white, rect, false, Color(1, 1, 1, _sprite_white))


func _draw_pieces(origin: Vector2, zoom: float) -> void:
	var order: Array[TBw2EvolutionPieces.Bit] = _pieces.bits.duplicate()
	order.sort_custom(func(a: TBw2EvolutionPieces.Bit, b: TBw2EvolutionPieces.Bit) -> bool: return a.pos.z < b.pos.z)
	var cell: float = float(TBw2EvolutionPieces.SPRITE_PIXELS) / TBw2EvolutionPieces.COLUMNS
	var white: float = float(_pieces.fade) / TBw2EvolutionPieces.WHITE
	var unit: float = TBw2EvolutionPieces.SPRITE_WIDTH / TBw2EvolutionPieces.COLUMNS
	for bit: TBw2EvolutionPieces.Bit in order:
		var at: Vector3 = TBw2EvolutionPieces.project(bit.pos)
		var side: float = unit * at.z * zoom
		var rect: Rect2 = Rect2(origin + Vector2(at.x, at.y) * zoom - Vector2(side, side) / 2.0, Vector2(side, side))
		var region: Rect2 = Rect2(bit.column * cell, bit.row * cell, cell, cell)
		for layer: int in 2:
			var shown: bool = bit.old_shown if layer == 0 else bit.new_shown
			if not shown:
				continue
			var texture: Texture2D = _old if layer == 0 else _new
			var whitened: Texture2D = _old_white if layer == 0 else _new_white
			if texture != null and white < 1.0:
				draw_texture_rect_region(texture, rect, region)
			if whitened != null and white > 0.0:
				draw_texture_rect_region(whitened, rect, region, Color(1, 1, 1, white))


func _draw_glow(origin: Vector2, zoom: float) -> void:
	if _glow == null or _glow_state == Glow.IDLE or _glow_state == Glow.DONE:
		return
	var t: float = _glow_frame / MODEL_FRAMES
	var centre: Vector2 = origin + Vector2(128.0, 96.0) * zoom
	for ring: int in 3:
		var width: float = (40.0 + 28.0 * ring) * t * zoom * 2.0
		var height: float = STAGE.y * zoom
		var rect: Rect2 = Rect2(centre - Vector2(width / 2.0, height / 2.0), Vector2(width, height))
		draw_texture_rect(_glow, rect, true, Color(1, 1, 0.95, (0.55 - ring * 0.12) * t))


func _draw_curtains(origin: Vector2, zoom: float) -> void:
	if _curtain == null or _curtain_frame < 0:
		return
	for sequence: Variant in _curtains:
		var frames: Array = (sequence as Dictionary).get("frames", [])
		var content: Array = _curtain_at(frames, _curtain_frame)
		if content.is_empty():
			continue
		var curtain_scale: Vector2 = Vector2(float(content[1]) / FX, float(content[2]) / FX)
		var centre: Vector2 = origin + (Vector2(128.0, 96.0) + Vector2(float(content[4]), float(content[5]))) * zoom
		var box: Vector2 = Vector2(maxf(128.0 * curtain_scale.x * zoom, size.x * 1.2), 32.0 * curtain_scale.y * zoom)
		draw_texture_rect(_curtain, Rect2(centre - box / 2.0, box), false)


## The frame of a curtain sequence at `at` frames: [duration, scale x, scale y, rotation, x, y].
static func _curtain_at(frames: Array, at: int) -> Array:
	var elapsed: int = 0
	for frame: Variant in frames:
		var entry: Array = frame
		elapsed += int(entry[0])
		if at < elapsed:
			return entry
	return frames[frames.size() - 1] if not frames.is_empty() else []
