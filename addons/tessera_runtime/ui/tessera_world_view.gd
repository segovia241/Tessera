class_name TesseraWorldView
extends Node
## Draws the running map at the game's base resolution, scaled by a whole number, while the window
## itself runs at full resolution in density-independent pixels, so in-game menus and the touch pad
## get crisp text and room to breathe. Used when the project setting tessera/ui/render_mode is "hd"
## (the default); the current scene's TesseraMap starts it, nothing has to be added to the scene.

const SETTING: String = "tessera/ui/render_mode"
const HD: String = "hd"
const PIXEL: String = "pixel"
const MODES: PackedStringArray = [HD, PIXEL]
const WORLD_LAYER: int = 1 << 19
const DISPLAY_LAYER: int = -128
const BACKGROUND: Color = Color(0.0, 0.0, 0.0, 1.0)

## Game settings to use instead of this project's, for a map that runs inside another project (an app
## playing a game's demo): "size" (Vector2i, the game's base resolution) and "texture_filter" (int).
static var game_override: Dictionary = {}

var map: Node2D
var base_size: Vector2i = Vector2i(256, 192)
var viewport: SubViewport
var display: TextureRect
## How much the base resolution is magnified: a whole number on a desktop (square, equal pixels);
## on a phone or tablet the fraction that fills the screen in 16:9, as the menus are.
var world_scale: float = 1.0
var world_rect: Rect2i = Rect2i()
var device_scale_override: float = 0.0

var _root: Window
var _handing_over: bool = false
var _layer: CanvasLayer
var _background: ColorRect
var _display_xform: Transform2D = Transform2D.IDENTITY
var _cameras: Array[Camera2D] = []
var _saved_mode: Window.ContentScaleMode
var _saved_aspect: Window.ContentScaleAspect
var _saved_size: Vector2i
var _saved_stretch: Window.ContentScaleStretch
var _saved_factor: float = 1.0
var _saved_cull: int = 0
var _saved_visibility: int = 1


## The render mode in use: the project setting, except on phones and tablets, which always draw in
## pixel mode: map, screens and messages share the one 16:9 game view scaled to fill the screen, so
## nothing is framed differently from the rest (the HD view's own window scaling cropped the map's
## sides on Android).
static func render_mode() -> String:
	if OS.has_feature("mobile"):
		return PIXEL
	var value: String = str(ProjectSettings.get_setting(SETTING, HD)).strip_edges().to_lower()
	return value if MODES.has(value) else HD


static func active(tree: SceneTree) -> TesseraWorldView:
	if tree == null or tree.root == null:
		return null
	for child: Node in tree.root.get_children(true):
		if child is TesseraWorldView and not child.is_queued_for_deletion():
			return child as TesseraWorldView
	return null


static func is_hd(node: Node) -> bool:
	if node == null or not node.is_inside_tree():
		return false
	var view: TesseraWorldView = active(node.get_tree())
	return view != null and node.get_viewport() == view._root


static func can_attach(target: Node2D) -> bool:
	if Engine.is_editor_hint() or target == null or not target.is_inside_tree() or render_mode() != HD:
		return false
	var tree: SceneTree = target.get_tree()
	var scene: Node = tree.current_scene
	if scene == null or not (scene == target or scene.is_ancestor_of(target)):
		return false
	return target.get_viewport() == tree.root and scene.get_parent() == tree.root


static func attach(target: Node2D) -> TesseraWorldView:
	if not can_attach(target):
		return null
	var current: TesseraWorldView = active(target.get_tree())
	if current != null:
		return current if current.map == target else null
	var view: TesseraWorldView = TesseraWorldView.new()
	view.name = "TesseraWorldView"
	view.map = target
	target.get_tree().root.add_child(view, false, Node.INTERNAL_MODE_BACK)
	return view


static func detach(target: Node2D) -> void:
	if target == null or not target.is_inside_tree():
		return
	var view: TesseraWorldView = active(target.get_tree())
	if view != null and view.map == target:
		if view._handing_over:
			view.map = null
		else:
			view.release()


## The next map that enters takes this view over (TMapTravel.switch_now) instead of the view being
## released and a new one made, so the screen keeps drawing through the change.
static func begin_hand_over(tree: SceneTree) -> void:
	var view: TesseraWorldView = active(tree)
	if view != null:
		view._handing_over = true


static func is_handing_over(tree: SceneTree) -> bool:
	var view: TesseraWorldView = active(tree)
	return view != null and view._handing_over


static func take_over(target: Node2D) -> void:
	var view: TesseraWorldView = active(target.get_tree())
	if view == null:
		return
	view._handing_over = false
	view.map = target
	target.visibility_layer = WORLD_LAYER
	view._adopt_cameras(target)


func _enter_tree() -> void:
	if viewport != null:
		return
	_root = get_tree().root
	base_size = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width", 256)),
		int(ProjectSettings.get_setting("display/window/size/viewport_height", 192)))
	base_size = (game_override.get("size", base_size) as Vector2i).max(Vector2i.ONE)
	viewport = SubViewport.new()
	viewport.name = "World"
	viewport.size = base_size
	viewport.world_2d = _root.world_2d
	viewport.transparent_bg = false
	viewport.audio_listener_enable_2d = false
	viewport.physics_object_picking = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var filter: int = int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter", 0))
	viewport.canvas_item_default_texture_filter = int(game_override.get("texture_filter", filter)) as Viewport.DefaultCanvasItemTextureFilter
	viewport.snap_2d_transforms_to_pixel = bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel", true))
	viewport.snap_2d_vertices_to_pixel = bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel", true))
	add_child(viewport)
	_layer = CanvasLayer.new()
	_layer.name = "Display"
	_layer.layer = DISPLAY_LAYER
	add_child(_layer)
	_background = ColorRect.new()
	_background.color = BACKGROUND
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_background)
	display = TextureRect.new()
	display.texture = viewport.get_texture()
	display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.stretch_mode = TextureRect.STRETCH_SCALE
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(display)
	_saved_mode = _root.content_scale_mode
	_saved_aspect = _root.content_scale_aspect
	_saved_size = _root.content_scale_size
	_saved_stretch = _root.content_scale_stretch
	_saved_factor = _root.content_scale_factor
	_saved_cull = _root.canvas_cull_mask
	_saved_visibility = map.visibility_layer
	map.visibility_layer = WORLD_LAYER
	_root.canvas_cull_mask = _saved_cull & ~WORLD_LAYER
	_adopt_cameras(map)
	get_tree().node_added.connect(_on_node_added)
	_root.size_changed.connect(relayout)
	process_priority = 1000
	relayout()


func release() -> void:
	if _root == null:
		return
	var tree: SceneTree = _root.get_tree()
	if tree != null and tree.node_added.is_connected(_on_node_added):
		tree.node_added.disconnect(_on_node_added)
	if _root.size_changed.is_connected(relayout):
		_root.size_changed.disconnect(relayout)
	for c: Camera2D in _cameras:
		if c.custom_viewport == viewport and c.is_inside_tree():
			c.custom_viewport = _root
	_cameras.clear()
	if is_instance_valid(map):
		map.visibility_layer = _saved_visibility
	_root.canvas_cull_mask = _saved_cull
	_root.canvas_transform = Transform2D.IDENTITY
	_root.content_scale_mode = _saved_mode
	_root.content_scale_aspect = _saved_aspect
	_root.content_scale_stretch = _saved_stretch
	_root.content_scale_factor = _saved_factor
	_root.content_scale_size = _saved_size
	_root = null
	queue_free()


func device_scale() -> float:
	return device_scale_override if device_scale_override > 0.0 else TRuntimeTheme.device_scale()


func window_size() -> Vector2i:
	return _root.size if _root != null else Vector2i.ZERO


func relayout() -> void:
	if _root == null:
		return
	var px: Vector2 = Vector2(_root.size).max(Vector2.ONE)
	var dev: float = device_scale()
	base_size = base_size.max(Vector2i.ONE)
	if viewport.size != base_size:
		viewport.size = base_size
	var logical: Vector2i = Vector2i((px / dev).floor()).max(Vector2i.ONE)
	if _root.content_scale_mode != Window.CONTENT_SCALE_MODE_CANVAS_ITEMS:
		_root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if _root.content_scale_aspect != Window.CONTENT_SCALE_ASPECT_EXPAND:
		_root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if _root.content_scale_stretch != Window.CONTENT_SCALE_STRETCH_FRACTIONAL:
		_root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	if not is_equal_approx(_root.content_scale_factor, 1.0):
		_root.content_scale_factor = 1.0
	if _root.content_scale_size != logical:
		_root.content_scale_size = logical
	var fit: float = minf(px.x / base_size.x, px.y / base_size.y)
	world_scale = maxf(1.0, fit) if OS.has_feature("mobile") else float(maxi(1, floori(fit)))
	var w: Vector2i = Vector2i((Vector2(base_size) * world_scale).floor())
	var top: int = 0
	if OS.has_feature("mobile"):
		var safe: Rect2i = Rect2i(DisplayServer.get_display_safe_area())
		top = maxi(0, safe.position.y - DisplayServer.window_get_position().y)
	var pos: Vector2i = Vector2i(floori((px.x - w.x) / 2.0), floori((px.y - w.y) / 2.0))
	if px.y > px.x:
		pos.y = mini(top, int(px.y) - w.y)
	world_rect = Rect2i(pos, w)
	var to_physical: Transform2D = _root.get_final_transform()
	_layer.transform = to_physical.affine_inverse()
	_background.position = Vector2.ZERO
	_background.size = px
	display.position = Vector2(pos)
	display.size = Vector2(w)
	_display_xform = to_physical.affine_inverse() * Transform2D(0.0, Vector2(world_scale, world_scale), 0.0, Vector2(pos))
	_sync_canvas()


func world_to_screen(world_point: Vector2) -> Vector2:
	return _display_xform * (viewport.canvas_transform * world_point)


func screen_rect() -> Rect2:
	return _display_xform * Rect2(Vector2.ZERO, Vector2(base_size))


func _process(_delta: float) -> void:
	_sync_canvas()


func _sync_canvas() -> void:
	if _root == null:
		return
	var t: Transform2D = _display_xform * viewport.canvas_transform
	if t != _root.canvas_transform:
		_root.canvas_transform = t


func _adopt_cameras(node: Node) -> void:
	if node is Camera2D:
		_adopt_camera(node as Camera2D)
	for child: Node in node.get_children(true):
		_adopt_cameras(child)


func _adopt_camera(c: Camera2D) -> void:
	if c.custom_viewport != null or _cameras.has(c):
		return
	var was_current: bool = c.is_inside_tree() and c.is_current()
	c.custom_viewport = viewport
	_cameras.append(c)
	c.tree_exiting.connect(_forget_camera.bind(c), CONNECT_ONE_SHOT)
	if was_current:
		c.make_current()
	c.force_update_scroll()
	c.reset_smoothing()


func _forget_camera(c: Camera2D) -> void:
	_cameras.erase(c)


func _on_node_added(node: Node) -> void:
	if node is Camera2D and is_instance_valid(map) and map.is_ancestor_of(node):
		_adopt_camera(node as Camera2D)
