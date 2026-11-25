class_name TesseraNameTags
extends Node
## Shows each player's name above their character during a multiplayer session. Tags are labels
## added as children of the character nodes when TesseraNetwork spawns them, so they follow the
## character for free. Place it anywhere in the map scene.

## Network to follow. Empty uses the first TesseraNetwork of the map.
@export var network: TesseraNetwork
## Also show the local player's own name while online.
@export var show_local: bool = false
## Text size in pixels of the map.
@export_range(4, 64) var font_size: int = 8
## Outline thickness in pixels of the map.
@export_range(0, 16) var outline_size: int = 2
## Text color.
@export var color: Color = Color.WHITE
## Outline color.
@export var outline_color: Color = Color(0.05, 0.05, 0.1, 0.9)
## Gap between the top of the character and the tag, in pixels of the map.
@export var gap: int = 1
## Widest tag in pixels of the map; longer names are cut.
@export var max_width: int = 96

var _settings: LabelSettings
var _tags: Dictionary[int, Label] = {}
var _local_tag: Label


func _ready() -> void:
	if network == null:
		network = TesseraNameTags.find_network(self)
	if network == null:
		return
	network.remote_player_spawned.connect(_on_spawned)
	network.remote_player_despawned.connect(_on_despawned)
	network.player_joined.connect(_on_player_joined)
	network.session_started.connect(_on_session_started)
	network.session_ended.connect(_on_session_ended)
	for peer_id: int in network.session.players().keys():
		var node: TesseraActor = network.remote_node(peer_id)
		if node != null:
			_on_spawned(peer_id, node)
	if network.is_online():
		_on_session_started()


func tag_for(peer_id: int) -> Label:
	var tag: Label = _tags.get(peer_id)
	return tag if is_instance_valid(tag) else null


func local_tag() -> Label:
	return _local_tag if is_instance_valid(_local_tag) else null


func tag_count() -> int:
	return _tags.size()


static func find_network(from: Node) -> TesseraNetwork:
	var top: Node = from
	while top.get_parent() != null and not (top is TesseraMap):
		top = top.get_parent()
	return _find_network_in(top)


static func _find_network_in(node: Node) -> TesseraNetwork:
	if node is TesseraNetwork:
		return node as TesseraNetwork
	for child: Node in node.get_children():
		var found: TesseraNetwork = _find_network_in(child)
		if found != null:
			return found
	return null


static func display_name(net: TesseraNetwork, peer_id: int) -> String:
	if net.has_method(&"player_display_name"):
		var s: String = net.call(&"player_display_name", peer_id)
		if not s.is_empty():
			return s
	var n: String = net.session.player_name_of(peer_id)
	return n if not n.is_empty() else "Player %d" % peer_id


static func local_peer_id_of(net: TesseraNetwork) -> int:
	if net.has_method(&"local_peer_id"):
		return net.call(&"local_peer_id")
	return net.session.local_peer_id()


func _label_settings() -> LabelSettings:
	if _settings == null:
		_settings = LabelSettings.new()
		_settings.font_size = font_size
		_settings.font_color = color
		_settings.outline_size = outline_size
		_settings.outline_color = outline_color
		_settings.line_spacing = 0
	return _settings


func _make_tag(node: TesseraActor, text: String) -> Label:
	var tag := Label.new()
	tag.name = "NameTag"
	tag.text = text
	tag.label_settings = _label_settings()
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tag.clip_text = true
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.z_index = 16
	var height: int = font_size + outline_size * 2 + 2
	var top: int = _character_height(node)
	tag.size = Vector2(max_width, height)
	tag.position = Vector2(-max_width / 2.0, -top - gap - height)
	node.add_child(tag, false, Node.INTERNAL_MODE_BACK)
	return tag


func _character_height(node: TesseraActor) -> int:
	if node.sheet != null:
		return node.sheet.get_height() / 4
	return node.tile_size()


func _on_spawned(peer_id: int, node: TesseraActor) -> void:
	_remove(peer_id)
	_tags[peer_id] = _make_tag(node, TesseraNameTags.display_name(network, peer_id))


func _on_despawned(peer_id: int) -> void:
	_remove(peer_id)


func _on_player_joined(peer_id: int, _player_name: String) -> void:
	var tag: Label = tag_for(peer_id)
	if tag != null:
		tag.text = TesseraNameTags.display_name(network, peer_id)


func _on_session_started() -> void:
	if not show_local:
		return
	_remove_local()
	var p: TesseraPlayer = network.player
	if p == null and network.map != null:
		var list: Array[TesseraPlayer] = network.map.get_players()
		p = list[0] if not list.is_empty() else null
	if p == null:
		return
	var id: int = TesseraNameTags.local_peer_id_of(network)
	var text: String = TesseraNameTags.display_name(network, id) if id != 0 else network.player_name
	_local_tag = _make_tag(p, text)


func _on_session_ended(_reason: String) -> void:
	for peer_id: int in _tags.keys():
		_remove(peer_id)
	_remove_local()


func _remove(peer_id: int) -> void:
	var tag: Label = _tags.get(peer_id)
	_tags.erase(peer_id)
	if is_instance_valid(tag):
		tag.queue_free()


func _remove_local() -> void:
	if is_instance_valid(_local_tag):
		_local_tag.queue_free()
	_local_tag = null
