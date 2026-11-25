class_name TBattleEvent
extends RefCounted
## One line of the Showdown battle protocol, split: `|move|p1a: Pikachu|Thunderbolt|p2a: Ditto|[from] ...`
## gives type "move", args ["p1a: Pikachu", "Thunderbolt", "p2a: Ditto"], actor "p1a: Pikachu" and the
## bracketed tags. A line that came split by `|split|` carries the private version (exact HP) for
## `private_side` and the public one in `public_event`.

var type: String = ""
var args: PackedStringArray = PackedStringArray()
var actor: String = ""
var from: String = ""
var of: String = ""
var tags: Dictionary[String, String] = {}
var line: String = ""
var private_side: String = ""
var public_event: TBattleEvent = null

static var _ident_regex: RegEx


static func parse(text: String) -> TBattleEvent:
	var event: TBattleEvent = TBattleEvent.new()
	event.line = text
	if not text.begins_with("|"):
		event.type = "text"
		event.args.append(text)
		return event
	var parts: PackedStringArray = text.substr(1).split("|")
	event.type = parts[0]
	for i: int in range(1, parts.size()):
		var part: String = parts[i]
		var close: int = part.find("]")
		if part.begins_with("[") and close > 1:
			var key: String = part.substr(1, close - 1)
			var value: String = part.substr(close + 1).strip_edges()
			match key:
				"from":
					event.from = value
				"of":
					event.of = value
				_:
					event.tags[key] = value
		else:
			event.args.append(part)
	if not event.args.is_empty() and is_pokemon_ident(event.args[0]):
		event.actor = event.args[0]
	return event


static func is_pokemon_ident(text: String) -> bool:
	if _ident_regex == null:
		_ident_regex = RegEx.create_from_string("^p[1-4][a-z]?: ")
	return _ident_regex.search(text) != null


func arg(index: int, default: String = "") -> String:
	return args[index] if index < args.size() else default


func has_tag(key: String) -> bool:
	return tags.has(key)


func actor_side() -> String:
	return actor.substr(0, 2)


func actor_slot() -> String:
	var colon: int = actor.find(":")
	return actor.substr(2, colon - 2) if colon > 2 else ""


func actor_name() -> String:
	var colon: int = actor.find(": ")
	return actor.substr(colon + 2) if colon >= 0 else actor


func is_private() -> bool:
	return not private_side.is_empty()


## What `side` may see of this event: the event itself, or its public version for the other sides.
func seen_by(side: String) -> TBattleEvent:
	if private_side.is_empty() or private_side == side or public_event == null:
		return self
	return public_event


func _to_string() -> String:
	return line
