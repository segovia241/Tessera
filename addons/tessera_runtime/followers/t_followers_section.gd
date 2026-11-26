class_name TFollowersSection
extends TSaveSection
## The save section of the companion who follows the player (`tessera.followers`), Black 2 /
## White 2's FieldFollowWk. `npc` is empty while nobody follows; otherwise it holds what
## `TFollowers` needs to bring the companion back: `persistent`, `sheet`, `name`, `script`,
## `message`, `local_id`, `trainer`, `scene` and `node` (the map and node it came from).

const ID: StringName = &"tessera.followers"
const VERSION: int = 1
const KEY_NPC: String = "npc"

static var _shared: TFollowersSection = null

var npc: Dictionary = {}


func _init() -> void:
	id = ID
	version = VERSION


## The registered section, created and registered on first use.
static func shared() -> TFollowersSection:
	if _shared == null or TSave.get_section(ID) != _shared:
		var existing: TFollowersSection = TSave.get_section(ID) as TFollowersSection
		if existing != null:
			_shared = existing
		else:
			_shared = TFollowersSection.new()
			var error: Error = TSave.register_section(_shared)
			if error != OK:
				push_warning("TFollowersSection: could not register the followers section (%s)" % error_string(error))
	return _shared


func reset() -> void:
	npc = {}


func write() -> Dictionary:
	return {KEY_NPC: npc.duplicate(true)}


func read(data: Dictionary) -> void:
	var loaded: Variant = data.get(KEY_NPC, {})
	npc = (loaded as Dictionary).duplicate(true) if loaded is Dictionary else {}
