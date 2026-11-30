class_name TesseraNameTags
extends Node
## Shows each player's name above their character during a multiplayer session. Tags are labels
## added as children of the character nodes when TesseraNetwork spawns them, so they follow the
## character for free. Tags of players sharing a cell stack upward in peer id order, so they never
## overlap. Place it anywhere in the map scene.
@warning_ignore_start("integer_division")

## Network to follow. Empty uses the first TesseraNetwork of the map.
@export var network: TesseraNetwork
## Also show the local player's own name while online.
@export var show_local: bool = false
## The tags' font (a pixel font at its own size, as the game's). Empty: the project's default font.
@export var font: Font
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
var _ranks: Dictionary[int, int] = {}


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
	network.session_failed.connect(_on_session_ended)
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
	var n: String = net.player_display_name(peer_id)
	return n if not n.is_empty() else String(TranslationServer.translate(&"MP_PLAYER_NUMBER")).format({"number": peer_id})


func _label_settings() -> LabelSettings:
	if _settings == null:
		_settings = LabelSettings.new()
		if font != null:
			_settings.font = font
		_settings.font_size = font_size
		_settings.font_color = color
		_settings.outline_size = outline_size
		_settings.outline_color = outline_color
		_settings.line_spacing = 0
	return _settings


func _make_tag(node: TesseraActor, text: String) -> Label:
	var tag: Label = Label.new()
	tag.name = "NameTag"
	tag.text = text
	tag.label_settings = _label_settings()
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tag.clip_text = true
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.z_index = 16
	node.add_child(tag, false, Node.INTERNAL_MODE_BACK)
	_place(tag, node)
	return tag


func refresh_tag(peer_id: int) -> void:
	var tag: Label = tag_for(peer_id)
	if tag == null:
		return
	tag.text = TesseraNameTags.display_name(network, peer_id)
	_place(tag, tag.get_parent() as TesseraActor, stack_rank(peer_id))


func _place(tag: Label, node: TesseraActor, rank: int = 0) -> void:
	var height: int = font_size + outline_size * 2 + 2
	tag.size = Vector2(max_width, height)
	tag.position = Vector2(-max_width / 2.0, -_character_height(node) - gap - height - rank * (font_size + outline_size))


func stack_rank(peer_id: int) -> int:
	return _ranks.get(peer_id, 0)


func _process(_delta: float) -> void:
	if network == null or _tags.is_empty():
		return
	var local_id: int = network.local_peer_id()
	for peer_id: int in _tags:
		_update_rank(peer_id, _tags[peer_id], local_id)
	if is_instance_valid(_local_tag):
		_update_rank(local_id, _local_tag, local_id)


func _update_rank(peer_id: int, tag: Label, local_id: int) -> void:
	if not is_instance_valid(tag):
		return
	var node: TesseraActor = tag.get_parent() as TesseraActor
	if node == null or node.actor == null:
		return
	var rank: int = 0
	for other_id: int in _tags:
		if other_id < peer_id and _shares_cell(_tags[other_id], node.actor):
			rank += 1
	if local_id < peer_id and is_instance_valid(_local_tag) and _local_tag != tag and _shares_cell(_local_tag, node.actor):
		rank += 1
	if _ranks.get(peer_id, 0) != rank:
		_ranks[peer_id] = rank
		_place(tag, node, rank)


func _shares_cell(tag: Label, actor: TActor) -> bool:
	if not is_instance_valid(tag):
		return false
	var node: TesseraActor = tag.get_parent() as TesseraActor
	return node != null and node.actor != null and node.actor != actor and node.actor.cell == actor.cell


func _character_height(node: TesseraActor) -> int:
	if node.sheet != null:
		return node.sheet.get_height() / TesseraActor.sheet_rows(node.sheet)
	return node.tile_size()


func _on_spawned(peer_id: int, node: TesseraActor) -> void:
	_remove(peer_id)
	_tags[peer_id] = _make_tag(node, TesseraNameTags.display_name(network, peer_id))


func _on_despawned(peer_id: int) -> void:
	_remove(peer_id)


func _on_player_joined(peer_id: int, _player_name: String) -> void:
	refresh_tag(peer_id)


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
	var id: int = network.local_peer_id()
	var text: String = TesseraNameTags.display_name(network, id) if id != 0 else network.player_name
	_local_tag = _make_tag(p, text)


func _on_session_ended(_reason: String) -> void:
	for peer_id: int in _tags.keys():
		_remove(peer_id)
	_remove_local()
	_ranks.clear()


func _remove(peer_id: int) -> void:
	var tag: Label = _tags.get(peer_id)
	_tags.erase(peer_id)
	_ranks.erase(peer_id)
	if is_instance_valid(tag):
		tag.queue_free()


func _remove_local() -> void:
	if is_instance_valid(_local_tag):
		_local_tag.queue_free()
	_local_tag = null
	if network != null:
		_ranks.erase(network.local_peer_id())
