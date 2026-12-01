extends TTest
## What every species and form of the installed battle Dex learns against a saved snapshot
## (`SNAPSHOT`): its level-up moves as the game reads them (the newest generation that has any,
## `TPokemon.level_up_moves`' rule, each move at its first level there) whole, and an md5 of each of
## its TM, egg and tutor lists of that generation. A change from PokéAPI, the Showdown layer or the
## builder shows here; when it is meant, the snapshot is written again with
## `TESSERA_SNAPSHOT_UPDATE=1 tests/run.sh test_species_learnset_snapshot`, and reviewed in git.

const SNAPSHOT: String = "res://tests/fixtures/species_learnset_snapshot.json"
const UPDATE_ENV: String = "TESSERA_SNAPSHOT_UPDATE"
const KINDS: Dictionary[String, String] = {"tm": "M", "egg": "E", "tutor": "T"}


func run() -> void:
	var now: Dictionary = {}
	for id: String in BattleDex.get_all_ids("species"):
		var species: BattleSpecies = BattleDex.get_species(id)
		if species == null or species.learnset.is_empty():
			continue
		now[id] = entry_of(species.learnset)
	now = JSON.parse_string(JSON.stringify(now)) as Dictionary
	if OS.get_environment(UPDATE_ENV) == "1":
		var out: FileAccess = FileAccess.open(ProjectSettings.globalize_path(SNAPSHOT), FileAccess.WRITE)
		out.store_string(JSON.stringify(now, "", true) + "\n")
		out.close()
		check(true, "snapshot written: %d species" % now.size())
		return
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SNAPSHOT)) if FileAccess.file_exists(SNAPSHOT) else null
	check(saved is Dictionary, "the snapshot is there")
	if not saved is Dictionary:
		return
	var changed: PackedStringArray = PackedStringArray()
	for id: String in now:
		if not (saved as Dictionary).has(id):
			changed.append(id + " added")
		elif JSON.stringify(now[id], "", true) != JSON.stringify((saved as Dictionary)[id], "", true):
			changed.append(_diff(id, now[id] as Dictionary, (saved as Dictionary)[id] as Dictionary))
	for id: String in saved as Dictionary:
		if not now.has(id):
			changed.append(id + " gone")
	check(now.size() > 1000, "the species with a learnset are there (%d)" % now.size())
	check(changed.is_empty(), "what they learn is unchanged (%d: %s)" % [changed.size(), changed.slice(0, 5)])


## {generation, levelup: [[level, move]...], tm/egg/tutor: md5 of the sorted list}.
static func entry_of(learnset: Dictionary[StringName, PackedStringArray]) -> Dictionary:
	var out: Dictionary = {}
	for generation: int in range(9, 0, -1):
		var prefix: String = "%dL" % generation
		var levelup: Array = []
		for move: StringName in learnset:
			for source: String in learnset[move]:
				if source.begins_with(prefix):
					levelup.append([int(source.substr(prefix.length())), String(move)])
					break
		if levelup.is_empty():
			continue
		levelup.sort_custom(func(a: Array, b: Array) -> bool:
			return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and str(a[1]) < str(b[1])))
		out["generation"] = generation
		out["levelup"] = levelup
		for kind: String in KINDS:
			var moves: PackedStringArray = PackedStringArray()
			for move: StringName in learnset:
				if learnset[move].has("%d%s" % [generation, KINDS[kind]]):
					moves.append(String(move))
			moves.sort()
			out[kind] = ",".join(moves).md5_text()
		return out
	return out


static func _diff(id: String, now: Dictionary, saved: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for key: Variant in now:
		if JSON.stringify(now[key], "", true) != JSON.stringify(saved.get(key), "", true):
			parts.append(str(key))
	return "%s (%s)" % [id, ", ".join(parts)]
