extends SceneTree
## Saves pictures of the data layers and of the banners shown when entering a map (needs a display):
## godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_place_name.gd -- <output folder>
## data_layers.png: the Collision and Behavior layers of Petalburg painted with the data tile set, as
## the editor shows them; data_overlay.png: the editor overlay of the same grid; place_name_plain.png,
## place_name_b2.png, place_name_w2.png: the banners while they stay; season_banner.png and
## season_banner_blend.png: the season banner while it stays and while it blends into the map.

const MAP: String = "res://tests/fixtures/pokebw2_maps/maps/petalburg_city.tscn"
const DATA_TILES: String = "res://templates/game_base/tilesets/collision_tiles.tres"
const PLAIN: String = "res://addons/tessera_runtime/screens/place_name/place_name_popup.tscn"
const BW2: String = "res://addons/tessera_pokebw2/screens/place_name/bw2_place_name_popup.tscn"

var _grid: TMapGrid


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if not args.is_empty() else OS.get_environment("HOME").path_join(".cache/tessera_tests/maps/shots")
	DirAccess.make_dir_recursive_absolute(out)
	TLocale.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/locale/tessera_locale.cfg")
	TLocale.set_locale("en")
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/maps/settings.cfg")
	TGameBoot.ensure()
	var view: Node2D = _map_view()
	root.add_child(view)
	await _save(out, "data_layers.png")
	for child: Node in view.get_children():
		if child is TileMapLayer and (child.name == &"Collision" or child.name == &"Behavior"):
			(child as TileMapLayer).visible = false
	var overlay: Node2D = Node2D.new()
	overlay.z_index = 100
	overlay.draw.connect(_draw_overlay.bind(overlay))
	view.add_child(overlay)
	await _save(out, "data_overlay.png")
	overlay.queue_free()
	var plain: TPlaceNamePopup = _popup(PLAIN)
	plain.show_place("Petalburg City")
	_settle(plain)
	await _save(out, "place_name_plain.png")
	plain.queue_free()
	var b2: TBw2PlaceNamePopup = _popup(BW2) as TBw2PlaceNamePopup
	b2.show_place("Petalburg City", load("res://addons/tessera_pokebw2/art/bw2/ui/place_name/icon_city.png") as Texture2D, {"season": 2})
	_settle(b2)
	await _save(out, "place_name_b2.png")
	b2.version = TBw2PlaceNamePopup.Version.W2
	b2.show_place("Route 102", load("res://addons/tessera_pokebw2/art/bw2/ui/place_name/icon_route_2.png") as Texture2D, {"season": 3})
	_settle(b2)
	await _save(out, "place_name_w2.png")
	b2.queue_free()
	var banner: TBw2SeasonBanner = (load(TBw2Season.SCENE) as PackedScene).instantiate() as TBw2SeasonBanner
	banner.auto_advance = false
	TMapOverlay.viewport(self, TMapOverlay.SEASON_LAYER).add_child(banner)
	banner.setup(1, 1)
	while banner.state != TBw2SeasonBanner.State.STAY:
		banner.step()
	for i: int in 20:
		banner.step()
	await _save(out, "season_banner.png")
	while banner.state != TBw2SeasonBanner.State.FADE_OUT:
		banner.step()
	for i: int in 9:
		banner.step()
	await _save(out, "season_banner_blend.png")
	quit()


func _map_view() -> Node2D:
	var map: TesseraMap = (load(MAP) as PackedScene).instantiate() as TesseraMap
	var data_tiles: TileSet = ResourceLoader.load(ProjectSettings.globalize_path(DATA_TILES), "TileSet") as TileSet
	var collision: TileMapLayer = map.find_collision_layer()
	collision.tile_set = data_tiles
	var behavior: TileMapLayer = TileMapLayer.new()
	behavior.name = "Behavior"
	behavior.tile_set = data_tiles
	map.add_child(behavior)
	var paint: Dictionary[Vector2i, int] = {}
	for x: int in range(8, 13):
		paint[Vector2i(x, 21)] = TBehavior.LEDGE_DOWN
	for x: int in range(14, 18):
		paint[Vector2i(x, 21)] = TBehavior.TALL_GRASS
	paint[Vector2i(18, 21)] = TBehavior.NO_RUN
	paint[Vector2i(19, 21)] = TBehavior.ICE
	paint[Vector2i(8, 22)] = TBehavior.WALL_UP
	paint[Vector2i(9, 22)] = TBehavior.WALL_UP_LEFT
	paint[Vector2i(10, 22)] = TBehavior.FORCE_RIGHT
	paint[Vector2i(11, 22)] = TBehavior.COUNTER
	paint[Vector2i(12, 22)] = TBehavior.NORMAL
	for cell: Vector2i in paint:
		behavior.set_cell(cell, TDataTiles.SOURCE_BEHAVIOR, TDataTiles.behavior_coords(paint[cell]))
	_grid = map.build_grid()
	var view: Node2D = Node2D.new()
	for child: Node in map.get_children():
		if child is TileMapLayer or child is Sprite2D:
			map.remove_child(child)
			child.owner = null
			view.add_child(child)
	collision.visible = true
	behavior.visible = true
	map.free()
	var camera: Camera2D = Camera2D.new()
	camera.zoom = Vector2(2, 2)
	camera.position = Vector2(14 * 16, 19 * 16)
	view.add_child(camera)
	return view


func _draw_overlay(canvas: Node2D) -> void:
	TesseraMap.draw_data_overlay(canvas, _grid, TMapGrid.ELEVATION_DEFAULT)


func _popup(path: String) -> TPlaceNamePopup:
	var p: TPlaceNamePopup = (load(path) as PackedScene).instantiate() as TPlaceNamePopup
	p.auto_advance = false
	TMapOverlay.viewport(self, TMapOverlay.PLACE_NAME_LAYER).add_child(p)
	return p


func _settle(p: TPlaceNamePopup) -> void:
	for i: int in 200:
		p.step()
		if p.mode == TPlaceNamePopup.Mode.WAIT and p.counter > 5:
			return


func _save(out: String, file: String) -> void:
	for i: int in 6:
		await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out.path_join(file))
	print("saved ", out.path_join(file))
