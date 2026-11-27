class_name TMapEvent
extends RefCounted
## One event of a map in the editor: the player's start, a character (person, sign, item ball: a
## `TesseraActor` with its `TesseraEvent` child) or a warp (`TesseraWarp`). Read from the map's node
## and kept as its raw property lines, so a save writes back every property the editor does not know
## as it was. The scripts and the character sheet are kept as paths: the map's ext resource ids are
## found or added when it is saved.

enum Kind { PLAYER, CHARACTER, WARP }

const ACTOR_SCRIPT: String = "res://addons/tessera_runtime/nodes/tessera_actor.gd"
const PLAYER_SCRIPT: String = "res://addons/tessera_runtime/nodes/tessera_player.gd"
const WARP_SCRIPT: String = "res://addons/tessera_runtime/nodes/tessera_warp.gd"
const EVENT_SCRIPT: String = "res://addons/tessera_runtime/script/nodes/tessera_event.gd"
const EVENT_CHILD: String = "Event"
## Properties written from the fields above, never copied raw.
const MANAGED: PackedStringArray = ["position", "script", "sheet"]

var kind: Kind = Kind.CHARACTER
var name: String = ""
var cell: Vector2i = Vector2i.ZERO
## The character sheet (`res://` path), "" for none.
var sheet: String = ""
## The node's other properties, raw, in their order.
var properties: Dictionary[String, String] = {}
## The `TesseraEvent` child's properties (script label, message, local id, flag), raw; null when the
## character has no such child.
var event: Dictionary = {}
var has_event: bool = false
## A module's component child (`component_scripts`: child name to script), its properties raw;
## `component_name` "" when the event has none.
var component_name: String = ""
var component: Dictionary[String, String] = {}
## Child names modules give events (the Pokémon module's `Pokemon`), with their scripts.
static var component_scripts: Dictionary[String, String] = {}
## Other child nodes, as their lines (their `parent` is rewritten when the event is renamed).
var other_children: Array[PackedStringArray] = []
## The node's unique id in the scene ("" for a new one).
var unique_id: String = ""


func copy() -> TMapEvent:
	var out: TMapEvent = TMapEvent.new()
	out.kind = kind
	out.name = name
	out.cell = cell
	out.sheet = sheet
	out.properties = properties.duplicate()
	out.event = event.duplicate()
	out.has_event = has_event
	out.component_name = component_name
	out.component = component.duplicate()
	for lines: PackedStringArray in other_children:
		out.other_children.append(lines.duplicate())
	out.unique_id = unique_id
	return out


## A new character, sign (no sheet, see-through) or item ball.
static func make_character(event_name: String, at: Vector2i, sheet_path: String, solid: bool = true) -> TMapEvent:
	var out: TMapEvent = TMapEvent.new()
	out.kind = Kind.CHARACTER
	out.name = event_name
	out.cell = at
	out.sheet = sheet_path
	if not solid:
		out.properties["solid"] = "false"
		out.properties["turns_to_talker"] = "false"
	out.has_event = true
	return out


static func make_warp(event_name: String, at: Vector2i) -> TMapEvent:
	var out: TMapEvent = TMapEvent.new()
	out.kind = Kind.WARP
	out.name = event_name
	out.cell = at
	return out


func script_path() -> String:
	match kind:
		Kind.PLAYER:
			return PLAYER_SCRIPT
		Kind.WARP:
			return WARP_SCRIPT
	return ACTOR_SCRIPT


## Cells covered (a warp's `size`; characters one).
func size() -> Vector2i:
	if kind == Kind.WARP:
		return TGodotText.vector2i(properties.get("size", "Vector2i(1, 1)"), Vector2i.ONE)
	return Vector2i.ONE


## The node position for `cell`: characters stand on the bottom middle of their cell, warps sit on
## its middle.
func position_for(tile: Vector2i) -> Vector2:
	if kind == Kind.WARP:
		return Vector2(cell * tile) + Vector2(tile) / 2.0
	return Vector2(cell.x * tile.x + tile.x / 2.0, (cell.y + 1) * tile.y)


## The cell of a node position (the reverse of `position_for`).
static func cell_for(position: Vector2, tile: Vector2i, warp: bool) -> Vector2i:
	if warp:
		return Vector2i(floori(position.x / tile.x), floori(position.y / tile.y))
	return Vector2i(floori(position.x / tile.x), floori((position.y - 1.0) / tile.y))


## A property as text: a string, a name, or the raw value for numbers and booleans.
func text(key: String, fallback: String = "") -> String:
	return value_text(properties.get(key, ""), fallback)


func event_text(key: String, fallback: String = "") -> String:
	return value_text(str(event.get(key, "")), fallback)


func set_string(key: String, value: String, name_value: bool = false) -> void:
	_put(properties, key, raw_string(value, name_value))


func set_raw(key: String, raw: String) -> void:
	_put(properties, key, raw)


## Sets a field of the `TesseraEvent` child, adding the child when the character has none.
func set_event_raw(key: String, raw: String) -> void:
	has_event = true
	_put(event, key, raw)


## Sets a field of the module component (an empty `raw` removes it).
func set_component_raw(key: String, raw: String) -> void:
	_put(component, key, raw)


func component_text(key: String, fallback: String = "") -> String:
	return value_text(component.get(key, ""), fallback)


func set_event_string(key: String, value: String) -> void:
	set_event_raw(key, raw_string(value))


## The node's lines (and its children's) with the ext resource ids `ext` gives for a type and path.
func to_lines(ext: Callable, tile: Vector2i) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var header: String = "[node name=\"%s\" type=\"Node2D\" parent=\".\"%s]" % [name, " unique_id=" + unique_id if not unique_id.is_empty() else ""]
	out.append(header)
	var at: Vector2 = position_for(tile)
	out.append("position = Vector2(%s, %s)" % [_number(at.x), _number(at.y)])
	out.append("script = ExtResource(\"%s\")" % ext.call("Script", script_path()))
	if not sheet.is_empty() and kind != Kind.WARP:
		out.append("sheet = ExtResource(\"%s\")" % ext.call("Texture2D", sheet))
	for key: String in properties:
		if not MANAGED.has(key):
			out.append("%s = %s" % [key, properties[key]])
	out.append("")
	if has_event and kind == Kind.CHARACTER:
		out.append("[node name=\"%s\" type=\"Node\" parent=\"%s\"]" % [EVENT_CHILD, name])
		out.append("script = ExtResource(\"%s\")" % ext.call("Script", EVENT_SCRIPT))
		for key: Variant in event:
			out.append("%s = %s" % [key, event[key]])
		out.append("")
	if not component_name.is_empty() and kind == Kind.CHARACTER:
		out.append("[node name=\"%s\" type=\"Node\" parent=\"%s\"]" % [component_name, name])
		out.append("script = ExtResource(\"%s\")" % ext.call("Script", component_scripts.get(component_name, "")))
		for key: String in component:
			out.append("%s = %s" % [key, component[key]])
		out.append("")
	for lines: PackedStringArray in other_children:
		out.append_array(lines)
		if not lines.is_empty() and not lines[lines.size() - 1].is_empty():
			out.append("")
	return out


## Renames the event and the `parent` of its other children.
func rename(new_name: String) -> void:
	for lines: PackedStringArray in other_children:
		if not lines.is_empty():
			lines[0] = lines[0].replace("parent=\"%s\"" % name, "parent=\"%s\"" % new_name).replace("parent=\"%s/" % name, "parent=\"%s/" % new_name)
	name = new_name


static func raw_string(value: String, name_value: bool = false) -> String:
	return ("&" if name_value else "") + "\"" + value.c_escape() + "\""


static func value_text(raw: String, fallback: String = "") -> String:
	var value: String = raw.strip_edges()
	if value.is_empty():
		return fallback
	return TGodotText.string_value(value.trim_prefix("&"))


static func _put(target: Dictionary, key: String, raw: String) -> void:
	if raw.is_empty():
		target.erase(key)
	else:
		target[key] = raw


static func _number(value: float) -> String:
	return str(int(value)) if is_equal_approx(value, roundf(value)) else str(value)
