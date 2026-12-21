extends TTest

const SHEET: String = "res://templates/pokebw2/assets/bw2/characters/bianca.png"
const WIDTH: int = 8
const HEIGHT: int = 6


func run() -> void:
	var cache: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/followers_3d")
	TSettings.user_path = cache.path_join("settings.cfg")
	TSave.directory = cache.path_join("saves")
	TMapTravel.change_scenes = false
	TGameBoot.ensure()
	TInputBindings.shared()
	TSave.new_game()
	TBw2Followers.set_count(2)
	TParty.current().add(TPokemon.create("oshawott", 20))
	TParty.current().add(TPokemon.create("snivy", 20))
	var map: TesseraMap3D = _make_map()
	root.add_child(map)
	await process_frame
	var followers: TFollowers = TFollowers.of(map)
	check(followers != null, "a 3D map gets the game's followers, as any map")
	if followers == null:
		return
	var chain: Array[TesseraActor] = followers.chain()
	check_eq(chain.size(), 2, "the party's first two Pokémon follow the player")
	if chain.size() < 2:
		return
	var player: TesseraPlayer = map.get_players()[0]
	map.view.sync()
	var first: Node3D = map.view.figure_of(chain[0])
	var second: Node3D = map.view.figure_of(chain[1])
	check(first != null and second != null, "each one is shown in the 3D view")
	check_eq(_sheet_of(first), chain[0].sheet, "with its own overworld sheet")
	for i: int in 3:
		check_eq(map.world.try_step(player.actor, TDir.RIGHT, TMotion.WALK), TCollision.NONE, "the player walks right (%d)" % i)
		for t: int in 16:
			map.tick()
			followers.update()
		map.view.sync()
	check_eq(player.actor.cell, Vector2i(5, 1), "three cells on")
	check_eq(chain[0].actor.cell, Vector2i(4, 1), "the first follower is one cell behind")
	check_eq(chain[1].actor.cell, Vector2i(3, 1), "the second one behind it")
	check(first.visible and first.position.is_equal_approx(Vector3(4.5, 0.0, 1.5)), "and they are shown on those cells")
	check(second.visible and second.position.is_equal_approx(Vector3(3.5, 0.0, 1.5)), "one after the other")
	check_eq(map.world.try_step(player.actor, TDir.DOWN, TMotion.WALK), TCollision.NONE, "the player walks down, onto higher ground")
	for t: int in 16:
		map.tick()
		followers.update()
	check_eq(map.world.try_step(player.actor, TDir.DOWN, TMotion.WALK), TCollision.NONE, "and on")
	for t: int in 16:
		map.tick()
		followers.update()
	map.view.sync()
	check_eq(chain[0].actor.cell, Vector2i(5, 2), "the follower climbs after the player")
	check(is_equal_approx(first.position.y, 1.0), "and is shown at the height of the ground it stands on")
	root.remove_child(map)
	map.queue_free()
	await process_frame
	TMapTravel.change_scenes = true


func _sheet_of(figure: Node3D) -> Texture2D:
	for piece: Node in figure.get_children():
		var part: MeshInstance3D = piece as MeshInstance3D
		var material: ShaderMaterial = part.material_override as ShaderMaterial
		if part.visible and material != null:
			return material.get_shader_parameter("sheet") as Texture2D
	return null


func _make_map() -> TesseraMap3D:
	var terrain: TModelTerrain3D = TModelTerrain3D.new()
	terrain.area = Rect2i(0, 0, WIDTH, HEIGHT)
	for y: int in HEIGHT:
		for x: int in WIDTH:
			terrain.heights.append(1.0 if y >= 2 else 0.0)
			terrain.blocked.append(0)
			terrain.behaviors.append(TBehavior.NORMAL)
	var map: TesseraMap3D = TesseraMap3D.new()
	map.name = &"Map"
	map.scene_file_path = "res://tests/followers_3d.tscn"
	map.auto_tick = false
	map.terrain = terrain
	map.properties = TBw2MapProperties.new()
	var player: TesseraPlayer = TesseraPlayer.new()
	player.name = &"Player"
	player.sheet = load(SHEET) as Texture2D
	player.camera_follow = false
	player.menu_on_action = false
	player.facing = TDir.RIGHT
	player.position = Vector2(2 * 16 + 8, 1 * 16 + 16)
	map.add_child(player)
	return map
