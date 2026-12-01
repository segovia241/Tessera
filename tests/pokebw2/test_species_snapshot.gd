extends TTest
## The battle data of every species and form of the installed battle Dex against a saved snapshot
## (`SNAPSHOT`): types, stats, abilities, size, gender, tags and what brings each form on. The
## recorded Showdown battles play only some of them; this sees any change in the others, from PokéAPI,
## the Showdown layer or the builder. When a change is meant, the snapshot is written again with
## `TESSERA_SNAPSHOT_UPDATE=1 tests/run.sh test_species_snapshot`, and the change reviewed in git.

const SNAPSHOT: String = "res://tests/fixtures/species_battle_snapshot.json"
const UPDATE_ENV: String = "TESSERA_SNAPSHOT_UPDATE"
## Showdown's keys of a species that the battle reads.
const KEYS: PackedStringArray = ["num", "name", "types", "baseStats", "abilities", "weightkg", "heightm", "gender", "genderRatio",
	"tags", "baseSpecies", "forme", "baseForme", "otherFormes", "cosmeticFormes", "isCosmeticForme", "changesFrom", "battleOnly",
	"requiredItem", "requiredItems", "requiredAbility", "requiredMove", "requiredTeraType", "canGigantamax", "cannotDynamax",
	"placeholderFor", "maxHP"]


func run() -> void:
	var now: Dictionary = {}
	for id: String in BattleDex.get_all_ids("species"):
		var species: BattleSpecies = BattleDex.get_species(id)
		if species == null:
			continue
		var raw: Dictionary = BattleDexSchema.to_showdown("species", species)
		var kept: Dictionary = {}
		for key: String in KEYS:
			if raw.has(key):
				kept[key] = raw[key]
		now[id] = kept
	if OS.get_environment(UPDATE_ENV) == "1":
		var out: FileAccess = FileAccess.open(ProjectSettings.globalize_path(SNAPSHOT), FileAccess.WRITE)
		out.store_string(JSON.stringify(now, "", true) + "\n")
		out.close()
		check(true, "snapshot written: %d species" % now.size())
		return
	now = JSON.parse_string(JSON.stringify(now)) as Dictionary
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SNAPSHOT)) if FileAccess.file_exists(SNAPSHOT) else null
	check(saved is Dictionary, "the snapshot is there")
	if not saved is Dictionary:
		return
	var added: PackedStringArray = PackedStringArray()
	var gone: PackedStringArray = PackedStringArray()
	var changed: PackedStringArray = PackedStringArray()
	for id: String in now:
		if not (saved as Dictionary).has(id):
			added.append(id)
		elif JSON.stringify(now[id], "", true) != JSON.stringify((saved as Dictionary)[id], "", true):
			changed.append("%s %s" % [id, _diff(now[id] as Dictionary, (saved as Dictionary)[id] as Dictionary)])
	for id: String in saved as Dictionary:
		if not now.has(id):
			gone.append(id)
	check(now.size() > 1400, "the installed species are there (%d)" % now.size())
	check(added.is_empty(), "no species added (%s)" % [added.slice(0, 10)])
	check(gone.is_empty(), "none gone (%s)" % [gone.slice(0, 10)])
	check(changed.is_empty(), "none changed (%d: %s)" % [changed.size(), changed.slice(0, 5)])


static func _diff(now: Dictionary, saved: Dictionary) -> String:
	var keys: PackedStringArray = PackedStringArray()
	for key: Variant in now:
		if JSON.stringify(now[key], "", true) != JSON.stringify(saved.get(key), "", true):
			keys.append("%s: %s -> %s" % [key, JSON.stringify(saved.get(key)), JSON.stringify(now[key])])
	for key: Variant in saved:
		if not now.has(key):
			keys.append("%s: gone" % key)
	return ", ".join(keys)
