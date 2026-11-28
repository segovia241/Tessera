extends SceneTree
## Surf on Route 104 and saves PNGs (needs a display):
## godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_surf.gd -- <output folder>
## Nate alone: `surf_start.png` (the Pokémon waits on the water before he hops on), `surf_one.png`
## (surfing, his two followers hidden) and `surf_one_landed.png` (back on land, the followers out).
## Then Rosa joins over the in-memory loopback from a second copy of the map drawn off screen:
## `surf_two.png` (Nate and Rosa surfing side by side, all followers hidden) and
## `surf_two_landed.png` (both just landed, each with their followers behind). Options and saves go
## to a scratch folder.

const ROUTE_104: String = "res://tests/fixtures/pokebw2_maps/maps/route_104.tscn"
const NATE: String = "res://templates/pokebw2/assets/bw2/characters/nate.png"
const ROSA: String = "res://templates/pokebw2/assets/bw2/characters/rosa.png"

var out: String = ""
var hub: TNetLoopback = TNetLoopback.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scratch: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/surf")
	out = args[0] if not args.is_empty() else scratch.path_join("shots")
	DirAccess.make_dir_recursive_absolute(out)
	TLocale.user_path = scratch.path_join("capture_locale.cfg")
	TSettings.user_path = scratch.path_join("capture_settings.cfg")
	TSave.directory = scratch.path_join("capture_saves")
	DirAccess.remove_absolute(TSettings.user_path)
	TLocale.set_locale("en")
	TGameBoot.ensure()
	TInputBindings.shared()
	TSave.new_game()
	var party: TParty = TParty.current()
	party.clear()
	for species: String in ["Pikachu", "Eevee"]:
		var pokemon: TPokemon = TPokemon.create(species, 30)
		pokemon.hp = pokemon.max_hp()
		party.add(pokemon)
	party.at(1).learn_move("surf", 0)
	TBw2Followers.set_count(2)
	physics_frame.connect(func() -> void: hub.advance())
	change_scene_to_file(ROUTE_104)
	await _frames(40)
	var map: TesseraMap = current_scene as TesseraMap
	var nate: TesseraPlayer = map.get_players()[0]
	var shore: Vector2i = _shore_pair(map)
	map.world.place_actor(nate.actor, shore, TDir.DOWN)
	TFollowers.of(map).place_all()
	await _frames(10)
	var started: Array[bool] = []
	_surf(nate, started)
	await _physics(9)
	await _shot("surf_start")
	await _until(func() -> bool: return not started.is_empty())
	await _swim(map, nate, TDir.DOWN, 2)
	await _shot("surf_one")
	await _swim(map, nate, TDir.UP, 2)
	await _land(map, nate)
	await _shot("surf_one_landed")
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(64, 64)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(view)
	var guest_map: TesseraMap = (load(ROUTE_104) as PackedScene).instantiate() as TesseraMap
	view.add_child(guest_map)
	await _frames(20)
	var rosa: TesseraPlayer = guest_map.get_players()[0]
	guest_map.world.place_actor(rosa.actor, shore + Vector2i(3, 0), TDir.DOWN)
	TFollowers.of(guest_map).place_all()
	var host_net: TesseraNetwork = map.get_node("Network") as TesseraNetwork
	var guest_net: TesseraNetwork = guest_map.get_node("Network") as TesseraNetwork
	host_net.wear(NATE)
	guest_net.wear(ROSA)
	host_net.player_name = "Nate"
	guest_net.player_name = "Rosa"
	host_net.start_with_peer(hub.create_server(), true)
	guest_net.start_with_peer(hub.create_client(2), false)
	await _until(func() -> bool:
		var line: TFollowers = host_net.remote_followers(2)
		return host_net.remote_node(2) != null and line != null and line.extras.size() == 2)
	await _physics(30)
	map.world.face(nate.actor, TDir.DOWN)
	guest_map.world.face(rosa.actor, TDir.DOWN)
	await _physics(10)
	var both: Array[bool] = []
	_surf(nate, both)
	_surf(rosa, both)
	await _until(func() -> bool: return both.size() == 2)
	await _swim_both(map, nate, guest_map, rosa, TDir.DOWN, 2)
	await _physics(20)
	await _shot("surf_two")
	await _swim_both(map, nate, guest_map, rosa, TDir.UP, 2)
	await _land_both(map, nate, guest_map, rosa)
	await _physics(4)
	await _shot("surf_two_landed")
	host_net.leave()
	guest_net.leave()
	DirAccess.remove_absolute(TSettings.user_path)
	quit()


func _shore_pair(map: TesseraMap) -> Vector2i:
	var g: TMapGrid = map.grid
	var best: Vector2i = Vector2i(20, 8)
	for y: int in range(g.rect.position.y, g.rect.end.y - 3):
		for x: int in range(g.rect.position.x, g.rect.end.x - 1):
			var ok: bool = true
			for dx: int in 4:
				var c: Vector2i = Vector2i(x + dx, y)
				if g.is_blocked(c) or g.is_water(c) or g.elevation_at(c) != 3 or g.behavior_at(c) != TBehavior.NORMAL:
					ok = false
				for dy: int in range(1, 4):
					var w: Vector2i = c + Vector2i(0, dy)
					if not g.is_water(w) or g.is_blocked(w):
						ok = false
			if ok:
				return Vector2i(x, y)
	return best


func _surf(player: TesseraActor, results: Array[bool]) -> void:
	results.append(await TSurf.start(player))


func _swim(map: TesseraMap, player: TesseraActor, dir: int, cells: int) -> void:
	for i: int in cells:
		await _until(func() -> bool: return not player.actor.is_moving())
		map.world.try_step(player.actor, dir, TMotion.FAST)
	await _until(func() -> bool: return not player.actor.is_moving())


func _swim_both(map: TesseraMap, a: TesseraActor, other_map: TesseraMap, b: TesseraActor, dir: int, cells: int) -> void:
	for i: int in cells:
		await _until(func() -> bool: return not a.actor.is_moving() and not b.actor.is_moving())
		map.world.try_step(a.actor, dir, TMotion.FAST)
		other_map.world.try_step(b.actor, dir, TMotion.FAST)
	await _until(func() -> bool: return not a.actor.is_moving() and not b.actor.is_moving())


func _land(map: TesseraMap, player: TesseraActor) -> void:
	await _until(func() -> bool: return not player.actor.is_moving())
	map.world.try_step(player.actor, TDir.UP, TMotion.HOP)
	await _until(func() -> bool: return not player.actor.is_moving())
	await _physics(4)


func _land_both(map: TesseraMap, a: TesseraActor, other_map: TesseraMap, b: TesseraActor) -> void:
	await _until(func() -> bool: return not a.actor.is_moving() and not b.actor.is_moving())
	map.world.try_step(a.actor, TDir.UP, TMotion.HOP)
	other_map.world.try_step(b.actor, TDir.UP, TMotion.HOP)
	await _until(func() -> bool: return not a.actor.is_moving() and not b.actor.is_moving())


func _until(done: Callable, limit: int = 600) -> void:
	for i: int in limit:
		if done.call():
			return
		await physics_frame


func _physics(count: int) -> void:
	for i: int in count:
		await physics_frame


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(shot_name: String) -> void:
	await _frames(3)
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out.path_join(shot_name + ".png"))
	print("shot ", shot_name)
