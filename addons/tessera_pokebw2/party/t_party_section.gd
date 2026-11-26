class_name TPartySection
extends TSaveSection
## The save section of the party (`pokebw2.party`). `shared()` is the one registered in `TSave`;
## its `party` is what `TParty.current()` returns. The party object stays the same across new
## games and loads: only its members change, so screens and scripts may keep a reference.

const ID: StringName = &"pokebw2.party"
const VERSION: int = 2
const KEY_MEMBERS: String = "members"

static var _shared: TPartySection = null

var party: TParty = TParty.new()


func _init() -> void:
	id = ID
	version = VERSION


## The registered section, created and registered on first use.
static func shared() -> TPartySection:
	if _shared == null or TSave.get_section(ID) != _shared:
		var existing: TPartySection = TSave.get_section(ID) as TPartySection
		if existing != null:
			_shared = existing
		else:
			_shared = TPartySection.new()
			var error: Error = TSave.register_section(_shared)
			if error != OK:
				push_warning("TPartySection: could not register the party section (%s)" % error_string(error))
	return _shared


func reset() -> void:
	party.clear()


func write() -> Dictionary:
	return {KEY_MEMBERS: party.to_data()}


func read(data: Dictionary) -> void:
	var loaded: TParty = TParty.from_data(data.get(KEY_MEMBERS))
	party.members = loaded.members
	party.changed.emit()


## Version 1 stored the members under "party", with "happiness" and "poke_ball" per member and
## the IVs and EVs as dictionaries (the dictionaries are still read as they are).
func migrate(data: Dictionary, from_version: int) -> Dictionary:
	if from_version >= 2:
		return data
	var list: Array = []
	var old: Variant = data.get("party", data.get(KEY_MEMBERS))
	if old is Array:
		for entry: Variant in old as Array:
			if not entry is Dictionary:
				continue
			var member: Dictionary = entry as Dictionary
			if member.has("happiness") and not member.has("friendship"):
				member["friendship"] = member["happiness"]
			if member.has("poke_ball") and not member.has("ball"):
				member["ball"] = member["poke_ball"]
			member.erase("happiness")
			member.erase("poke_ball")
			list.append(member)
	return {KEY_MEMBERS: list}


func summary() -> Dictionary:
	return {"members": party.summary()}
