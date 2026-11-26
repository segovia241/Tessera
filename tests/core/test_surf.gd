extends TTest
## Field Surf in the runtime: the water and land rules with Emerald elevations (water at 1, land at
## 3), TSurf (asker, start, blocked starts, debug placement) and how a TesseraActor draws surfing.

const LAND: int = 3
const RAISED: int = 4
const WATER: int = 1


class Held:
	extends TInputSource
	var dir: int = TDir.NONE
	var interact: bool = false

	func direction() -> int:
		return dir

	func interact_pressed() -> bool:
		var pressed: bool = interact
		interact = false
		return pressed


var _map: TesseraMap
var _player: TesseraPlayer
var _input: Held = Held.new()
var _asked: Array[TesseraPlayer] = []
var _results: Array[bool] = []
var _surf_events: Array[bool] = []


func run() -> void:
	TGameBoot.ensure()
	_build()
	await process_frame
	_shape_grid()
	_test_rules()
	_test_detection()
	await _test_start_and_land()
	await _test_blocked_starts()
	_test_debug_placement()
	_test_sheet_lookup()
	TSurf.set_asker(Callable())
	_map.queue_free()
	await process_frame


func _sheet(color: Color, rows: int) -> ImageTexture:
	var img: Image = Image.create(96, 32 * rows, false, Image.FORMAT_RGBA8)
	img.fill(color)
	return ImageTexture.create_from_image(img)


func _build() -> void:
	_map = TesseraMap.new()
	_map.name = &"Bay"
	var ground: TileMapLayer = TileMapLayer.new()
	ground.tile_set = TScriptFixtures.tileset()
	_map.add_child(ground)
	for y: int in 7:
		for x: int in 9:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
	_player = TesseraPlayer.new()
	_player.name = &"Player"
	_player.camera_follow = false
	_player.facing = TDir.RIGHT
	_player.position = TScriptFixtures.at(Vector2i(4, 3))
	_player.sheet = _sheet(Color.RED, 8)
	_player.surf_sheet = _sheet(Color.BLUE, 4)
	var mount: Image = Image.create(96, 32, false, Image.FORMAT_RGBA8)
	mount.fill(Color.GREEN)
	_player.surf_mount = ImageTexture.create_from_image(mount)
	_map.add_child(_player)
	var swimmer: TesseraActor = TScriptFixtures.actor("Swimmer", Vector2i(5, 4))
	_map.add_child(swimmer)
	root.add_child(_map)
	_player.input_sources = [_input] as Array[TInputSource]
	_player.surfing_changed.connect(func(on: bool) -> void: _surf_events.append(on))


func _shape_grid() -> void:
	var g: TMapGrid = _map.grid
	for y: int in 7:
		for x: int in 9:
			var c: Vector2i = Vector2i(x, y)
			if x >= 5:
				g.set_cell(c, false, WATER, TBehavior.WATER)
			else:
				g.set_cell(c, false, LAND, TBehavior.NORMAL)
	g.set_cell(Vector2i(4, 1), false, RAISED, TBehavior.NORMAL)
	g.set_cell(Vector2i(5, 5), true, WATER, TBehavior.WATER)
	_map.world.place_actor(_player.actor, Vector2i(4, 3), TDir.RIGHT)
	var swimmer: TActor = (_map.find_child("Swimmer", true, false) as TesseraActor).actor
	_map.world.place_actor(swimmer, Vector2i(5, 4), TDir.DOWN)
	swimmer.swimming = true


func _test_rules() -> void:
	var world: TWorld = _map.world
	var a: TActor = TActor.new(Vector2i(4, 2), TDir.RIGHT)
	a.id = 500
	world.add_actor(a)
	check_eq(a.elevation, LAND, "rules: the walker stands at elevation 3")
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.BLOCKED | TCollision.HEIGHT, "rules: walking into water is blocked")
	check_eq(world.check_step(a, TDir.RIGHT, TMotion.HOP), TCollision.NONE, "rules: hopping from 3 onto water at 1 is allowed (Emerald)")
	world.place_actor(a, Vector2i(4, 1), TDir.RIGHT)
	check_eq(a.elevation, RAISED, "rules: on the raised cell the walker is at 4")
	check(world.check_step(a, TDir.RIGHT, TMotion.HOP) & TCollision.HEIGHT, "rules: no hop into water from elevation 4")
	world.place_actor(a, Vector2i(5, 2), TDir.LEFT)
	a.swimming = true
	check_eq(a.elevation, WATER, "rules: the swimmer is at 1")
	check_eq(world.resolve_move(a, TDir.LEFT), TCollision.LEAVE_WATER, "rules: landing from 1 onto 3 is allowed")
	check_eq(world.check_step(a, TDir.LEFT, TMotion.HOP), TCollision.NONE, "rules: the authority accepts the landing hop")
	world.place_actor(a, Vector2i(5, 1), TDir.LEFT)
	check(world.resolve_move(a, TDir.LEFT) != TCollision.LEAVE_WATER, "rules: no landing on a cell at 4")
	world.place_actor(a, Vector2i(6, 2), TDir.RIGHT)
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.NONE, "rules: the swimmer moves on the water")
	world.remove_actor(a.id)


func _test_detection() -> void:
	var world: TWorld = _map.world
	var a: TActor = _player.actor
	check_eq(TSurf.water_ahead(world, a), Vector2i(5, 3), "detect: the water ahead")
	world.face(a, TDir.LEFT)
	check(not TSurf.faces_water(world, a), "detect: facing land is not water")
	world.face(a, TDir.RIGHT)
	TSurf.set_asker(Callable())
	check(not TSurf.on_interact(_player), "detect: nothing happens without an asker")
	TSurf.set_asker(func(p: TesseraPlayer) -> void: _asked.append(p))
	check(TSurf.on_interact(_player), "detect: the asker is called facing water")
	check_eq(_asked.size(), 1, "detect: once")
	world.face(a, TDir.UP)
	check(not TSurf.on_interact(_player), "detect: not facing water")
	world.face(a, TDir.RIGHT)


func _run_start(player: TesseraActor) -> void:
	_results.append(await TSurf.start(player))


func _ticks(n: int) -> void:
	for i: int in n:
		await physics_frame


func _until(done: Callable, limit: int = 240) -> bool:
	for i: int in limit:
		if done.call():
			return true
		await physics_frame
	return done.call()


func _test_start_and_land() -> void:
	var a: TActor = _player.actor
	_asked.clear()
	_input.interact = true
	await _ticks(2)
	check_eq(_asked.size(), 1, "interact facing water calls the asker")
	_run_start(_player)
	await _ticks(3)
	check(_player.is_surf_mount_shown(), "start: the mount waits on the water")
	check(not a.swimming and not _player.is_surfing(), "start: the player has not hopped yet")
	check(_player.player_controller.is_locked(), "start: the player is locked")
	check(TSurf.is_busy(_player), "start: busy")
	_run_start(_player)
	check_eq(_results, [false] as Array[bool], "start: a second start while busy is refused")
	var mount: Sprite2D = _mount_sprite()
	check(mount != null and is_equal_approx(mount.global_position.x, 72.0), "start: the mount waits on the cell ahead (x %s)" % (str(mount.global_position) if mount != null else "none"))
	var done: bool = await _until(func() -> bool: return _results.size() == 2)
	check(done and _results[1], "start: Surf started")
	check(a.swimming and _player.is_surfing(), "start: the player surfs")
	check_eq(_surf_events, [true] as Array[bool], "start: surfing_changed(true) once")
	check_eq(a.cell, Vector2i(5, 3), "start: on the water cell")
	check_eq(a.elevation, WATER, "start: at the water's elevation")
	check(not _player.player_controller.is_locked(), "start: unlocked after the hop")
	check(_player.is_riding(), "start: riding")
	check(_sprite().texture == _player.surf_sheet, "start: wearing the surf sheet")
	check(_player.is_surf_mount_shown(), "start: the mount is under the player")
	var bobs: Dictionary[int, bool] = {}
	for i: int in 30:
		await physics_frame
		bobs[_player.surf_bob_pixels()] = true
	check_eq(bobs.keys().size(), 4, "bob: the player and mount bob through 4 heights (%s)" % str(bobs.keys()))
	_input.dir = TDir.RIGHT
	var moved: bool = await _until(func() -> bool: return a.is_moving())
	check(moved and a.motion == TMotion.FAST, "swim: surfing moves at FAST")
	_input.dir = TDir.NONE
	await _until(func() -> bool: return not a.is_moving())
	check_eq(a.cell, Vector2i(6, 3), "swim: one cell")
	_input.dir = TDir.LEFT
	await _until(func() -> bool: return a.cell == Vector2i(5, 3) and not a.is_moving())
	var hopping: bool = await _until(func() -> bool: return a.is_moving() and a.motion == TMotion.HOP)
	_input.dir = TDir.NONE
	check(hopping, "land: pushing toward land hops off")
	check(not _player.is_surfing() and _player.is_riding(), "land: surfing ends when the hop starts, the player rides until it lands")
	check(mount != null and mount.visible and is_equal_approx(mount.global_position.x, 72.0), "land: the mount stays on the water")
	await _until(func() -> bool: return not a.is_moving())
	check_eq(a.cell, Vector2i(4, 3), "land: on land")
	check_eq(a.elevation, LAND, "land: back at elevation 3")
	check(not _player.is_riding() and not _player.is_surf_mount_shown(), "land: the mount is gone")
	check(_sprite().texture == _player.sheet, "land: wearing the walking sheet")
	check_eq(_surf_events, [true, false] as Array[bool], "land: surfing_changed(false)")


func _test_blocked_starts() -> void:
	var world: TWorld = _map.world
	var a: TActor = _player.actor
	world.place_actor(a, Vector2i(4, 1), TDir.RIGHT)
	check(not TSurf.faces_water(world, a), "blocked: not from a cell at elevation 4")
	world.place_actor(a, Vector2i(4, 5), TDir.RIGHT)
	check(not TSurf.faces_water(world, a), "blocked: not onto blocked water")
	world.place_actor(a, Vector2i(4, 4), TDir.RIGHT)
	check(not TSurf.faces_water(world, a), "blocked: not onto a character in the water")
	_results.clear()
	await _run_start(_player)
	check_eq(_results, [false] as Array[bool], "blocked: start refuses")
	check(not _player.player_controller.is_locked() and not TSurf.is_busy(_player), "blocked: nothing stays locked")
	world.place_actor(a, Vector2i(5, 1), TDir.LEFT)
	a.swimming = true
	check(world.resolve_move(a, TDir.LEFT) != TCollision.LEAVE_WATER, "blocked: no landing onto elevation 4")
	world.place_actor(a, Vector2i(5, 2), TDir.LEFT)
	var walker: TActor = TActor.new(Vector2i(4, 2), TDir.DOWN)
	walker.id = 501
	world.add_actor(walker)
	check_eq(world.resolve_move(a, TDir.LEFT), TCollision.HEIGHT | TCollision.ACTOR, "blocked: no landing onto someone on the shore")
	world.remove_actor(walker.id)
	check_eq(world.resolve_move(a, TDir.LEFT), TCollision.LEAVE_WATER, "blocked: lands once the shore is free")
	world.place_actor(a, Vector2i(4, 3), TDir.RIGHT)
	a.swimming = false


func _test_debug_placement() -> void:
	var a: TActor = _player.actor
	check(TSurf.place_on_water(_player), "debug: placed on water")
	check(a.swimming and _map.grid.is_water(a.cell) and a.cell != Vector2i(5, 4), "debug: on a free water cell (%s)" % str(a.cell))
	_map.tick()
	check(_player.is_surfing() and _player.is_riding(), "debug: drawn surfing")
	check(TSurf.place_on_land(_player), "debug: back on land")
	check(not a.swimming and not _map.grid.is_water(a.cell), "debug: on land (%s)" % str(a.cell))
	_map.tick()
	check(not _player.is_surfing(), "debug: drawn on foot")


func _test_sheet_lookup() -> void:
	check(TesseraActor.surf_sheet_beside(null) == null, "sheet: none for no sheet")
	check(TesseraActor.surf_sheet_beside(_sheet(Color.WHITE, 4)) == null, "sheet: none for a sheet without a file")
	var plain: TesseraActor = TesseraActor.new()
	check(plain.resolved_surf_mount() == TesseraActor.default_surf_mount, "sheet: the default mount when none is set")
	plain.free()


func _sprite() -> Sprite2D:
	return _player.get_child(2, true) as Sprite2D


func _mount_sprite() -> Sprite2D:
	return _player.get_child(1, true) as Sprite2D
