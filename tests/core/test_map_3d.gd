extends TTest

const SHEET: String = "res://templates/pokebw2/assets/bw2/characters/bianca.png"


class Painted:
	extends Node2D

	func view_picture() -> Dictionary:
		return {"texture": load(SHEET), "region": Rect2(4.0, 8.0, 16.0, 12.0), "corner": Vector2(-8.0, -2.0)}


func run() -> void:
	var cache: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/map_3d")
	TSettings.user_path = cache.path_join("settings.cfg")
	TSave.directory = cache.path_join("saves")
	TMapTravel.change_scenes = false
	TGameBoot.ensure()
	TInputBindings.shared()
	TSave.new_game()
	var map: TesseraMap3D = _make_map()
	root.add_child(map)
	await process_frame
	var g: TMapGrid = map.grid
	check_eq(g.rect, Rect2i(10, 20, 4, 3), "the grid covers the terrain's area, wherever it starts")
	check_eq(map.get_tile_size(), 16, "a cell is 16 pixels for the map's 2D nodes")
	check(g.is_blocked(Vector2i(13, 20)) and not g.is_blocked(Vector2i(10, 20)), "the terrain says which cells block")
	check(g.is_tall_grass(Vector2i(12, 20)), "tall grass keeps its behavior")
	check(g.is_water(Vector2i(10, 22)), "water keeps its behavior")
	check_eq(g.elevation_at(Vector2i(11, 21)), map.default_elevation, "every cell is on the map's elevation: heights do not block")
	check_eq(map.height_at(Vector2i(11, 21)), 1.5, "a cell's height comes from the terrain")
	check(is_equal_approx(map.height_at_point(Vector2(11.5, 21.0)), 1.25), "between two cells the ground is between their heights")
	check(is_equal_approx(map.height_at_point(Vector2(10.5, 19.0)), 1.0), "past the edge it keeps the edge's height")
	check(not map.visible, "the 2D nodes are not drawn while the game runs")
	var view: TMapView3D = map.view
	check(view != null and view.camera != null and view.camera.current, "the map makes its 3D view, with the camera")
	var mesh: MeshInstance3D = map.find_models().get_child(0) as MeshInstance3D
	var shown: ShaderMaterial = mesh.get_surface_override_material(0) as ShaderMaterial
	check(shown != null, "the models are drawn with the DS material")
	check_eq(shown.get_shader_parameter("wrap"), Vector2i(0, 2), "with the wrap modes the terrain names")
	var player: TesseraPlayer = map.get_players()[0]
	check_eq(player.actor.cell, Vector2i(11, 20), "the player stands on the cell its 2D node is on")
	var figure: Node3D = view.figure_of(player)
	check(figure != null and figure.position.is_equal_approx(Vector3(11.5, 1.0, 20.5)), "and is shown at the center of that cell, on the ground")
	var flat: MeshInstance3D = null
	var upright: MeshInstance3D = null
	for piece: Node in figure.get_children():
		var part: MeshInstance3D = piece as MeshInstance3D
		if not part.visible:
			continue
		if part.material_override is StandardMaterial3D:
			flat = part
		elif part.material_override is ShaderMaterial:
			upright = part
	check(upright != null, "its sprite is a picture that faces the camera")
	check(flat != null and absf(flat.transform.basis.y.y) < 0.001, "its shadow lies on the ground")
	var material: ShaderMaterial = upright.material_override as ShaderMaterial
	check_eq(material.get_shader_parameter("sheet"), player.sheet, "the picture is the character's sheet")
	check_eq(material.get_shader_parameter("region"), Vector4(0.0, 0.0, 32.0, 32.0), "its frame facing down")
	check_eq(material.get_shader_parameter("offset"), Vector2(0.0, 0.0), "with its feet on the character's place")
	var pitch: float = deg_to_rad(map.camera_pitch)
	var aim: Vector3 = figure.position + Vector3(0.0, TMapView3D.CAMERA_AIM, 0.0)
	check(view.camera.position.is_equal_approx(aim + Vector3(0.0, sin(pitch), cos(pitch)) * map.camera_distance), "the camera is behind and above the player, at B2W2's distance and angle")
	check(map.has_ground_view(), "what is drawn over the screen can ask where the ground is")
	var middle: Vector2 = view.get_viewport().get_visible_rect().size / 2.0
	var under: Vector3 = map.ground_view() * Vector3(middle.x, middle.y, 1.0)
	var looked_at: Vector3 = view.camera.global_position - view.camera.global_basis.z * ((view.camera.global_position.y - 1.0) / view.camera.global_basis.z.y)
	check((Vector2(under.x, under.y) / under.z).distance_to(Vector2(looked_at.x, looked_at.z) * 16.0) < 0.01, "the middle of the screen is the ground the camera looks at, in the map's pixels")
	var feet: Vector2 = view.camera.unproject_position(figure.position)
	var below: Vector3 = map.ground_view() * Vector3(feet.x, feet.y, 1.0)
	check((Vector2(below.x, below.y) / below.z).distance_to(Vector2(11.5, 20.5) * 16.0) < 0.05, "and the pixel at the player's feet is the player's place")
	check_eq(map.world.try_step(player.actor, TDir.DOWN, TMotion.WALK), TCollision.NONE, "the player walks onto higher ground")
	for i: int in 8:
		map.tick()
	view.sync()
	check(figure.position.y > 1.0 and figure.position.y < 1.5 and figure.position.z > 20.5, "and is shown climbing, half way")
	check_eq(material.get_shader_parameter("region").y, 0.0, "walking down shows the sheet's first row")
	for i: int in 16:
		map.tick()
	view.sync()
	check(figure.position.is_equal_approx(Vector3(11.5, 1.5, 21.5)), "up to the next cell's height")
	check(view.camera.position.y > aim.y + sin(pitch) * map.camera_distance, "the camera rises with the player")
	map.world.face(player.actor, TDir.LEFT)
	map.tick()
	view.sync()
	check_eq(material.get_shader_parameter("region"), Vector4(0.0, 64.0, 32.0, 32.0), "a turn shows the row of that side")
	var drawn: Painted = Painted.new()
	drawn.position = Vector2(0.0, -40.0)
	player.add_child(drawn)
	view.sync()
	var painted: ShaderMaterial = null
	for piece: Node in figure.get_children():
		var part: MeshInstance3D = piece as MeshInstance3D
		var shown_with: ShaderMaterial = part.material_override as ShaderMaterial
		if part.visible and shown_with != null and shown_with.get_shader_parameter("region") == Vector4(4.0, 8.0, 16.0, 12.0):
			painted = shown_with
	check(painted != null, "something a character draws in code is shown when it says what it draws (view_picture)")
	check(painted != null and painted.get_shader_parameter("offset") == Vector2(0.0, 30.0), "at its place over the character")
	player.remove_child(drawn)
	drawn.free()
	var effect: TStepEffects.Effect = TStepEffects.Effect.new()
	effect.texture = player.sheet
	effect.frames = 1
	effect.hold = true
	var grass: TStepEffectSprite = TStepEffectSprite.new()
	grass.setup(effect, player.actor, player.actor.cell, map)
	map.add_child(grass)
	view.sync()
	var standing: Node3D = view.effect_figure_of(grass)
	check(standing != null and standing.visible, "a step effect on a cell (tall grass) is shown in the 3D view")
	check(standing != null and standing.position.is_equal_approx(Vector3(player.actor.cell.x + 0.5, map.height_at(player.actor.cell), player.actor.cell.y + 0.5)), "on its cell, at the ground's height")
	map.remove_child(grass)
	grass.free()
	view.sync()
	check(not is_instance_valid(standing) or standing.is_queued_for_deletion(), "and leaves with it")
	var other: TesseraActor = TesseraActor.new()
	other.name = &"Other"
	other.sheet = load(SHEET) as Texture2D
	other.position = Vector2(10 * 16 + 8, 21 * 16 + 16)
	map.add_child(other)
	map.register_actor_node(other)
	view.sync()
	var second: Node3D = view.figure_of(other)
	check(second != null and second.position.is_equal_approx(Vector3(10.5, 1.0, 21.5)), "a character added while the map runs is shown too")
	other.visible = false
	view.sync()
	check(not second.visible, "a hidden character is not shown")
	map.unregister_actor_node(other)
	other.queue_free()
	view.sync()
	check(view.figure_of(other) == null, "and one that leaves the map leaves the view")
	root.remove_child(map)
	map.queue_free()
	await process_frame
	var plain: TesseraMap3D = TesseraMap3D.new()
	plain.auto_tick = false
	root.add_child(plain)
	await process_frame
	check(plain.visible and plain.view == null, "without terrain it is a plain TesseraMap, drawn in 2D")
	root.remove_child(plain)
	plain.queue_free()
	await process_frame
	TMapTravel.change_scenes = true


func _make_map() -> TesseraMap3D:
	var terrain: TModelTerrain3D = TModelTerrain3D.new()
	terrain.area = Rect2i(10, 20, 4, 3)
	terrain.heights = PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0, 1.5, 1.5, 1.0, 1.0, 1.5, 1.5, 1.0])
	terrain.blocked = PackedInt32Array([0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0])
	terrain.behaviors = PackedInt32Array([TBehavior.NORMAL, TBehavior.NORMAL, TBehavior.TALL_GRASS, TBehavior.NORMAL,
		TBehavior.NORMAL, TBehavior.NORMAL, TBehavior.NORMAL, TBehavior.NORMAL,
		TBehavior.WATER, TBehavior.NORMAL, TBehavior.NORMAL, TBehavior.NORMAL])
	terrain.wraps = {"": {"ground": [TModelMaterial3D.GL_CLAMP, TModelMaterial3D.GL_MIRROR]}}
	var map: TesseraMap3D = TesseraMap3D.new()
	map.name = &"Map"
	map.scene_file_path = "res://tests/map_3d.tscn"
	map.auto_tick = false
	map.terrain = terrain
	var models: Node3D = Node3D.new()
	models.name = TesseraMap3D.MODELS_NAME
	map.add_child(models)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.resource_name = "ground"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.material = material
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = plane
	models.add_child(mesh)
	var player: TesseraPlayer = TesseraPlayer.new()
	player.name = &"Player"
	player.sheet = load(SHEET) as Texture2D
	player.camera_follow = false
	player.menu_on_action = false
	player.position = Vector2(11 * 16 + 8, 20 * 16 + 16)
	map.add_child(player)
	return map
