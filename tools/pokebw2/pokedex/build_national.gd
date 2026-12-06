extends SceneTree
## Writes the National Pokédex order the Pokédex screen lists (`TBw2DexList.NATIONAL_FILE`): one
## [number, Showdown id, name] for each base species of the battle Dex numbered 1 or more (forms
## and Showdown's fakemon, numbered 0 or less, left out), by number. Run it after the battle Dex's
## species change:
##     godot --headless --path . -s tools/pokebw2/pokedex/build_national.gd

const OUT: String = "res://addons/tessera_pokebw2/pokedex/national.json"


func _initialize() -> void:
	var by_number: Dictionary[int, Array] = {}
	for id: String in BattleDex.get_all_ids("species"):
		var species: BattleSpecies = BattleDex.get_species(id)
		if species == null or species.num <= 0 or not species.base_species.is_empty() and species.base_species != species.name:
			continue
		if by_number.has(species.num):
			continue
		by_number[species.num] = [species.num, String(species.get_id()), species.name]
	var numbers: Array[int] = by_number.keys()
	numbers.sort()
	var list: Array = []
	for number: int in numbers:
		list.append(by_number[number])
	var file: FileAccess = FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string(JSON.stringify(list))
	file.close()
	print("national: %d species, %d to %d" % [list.size(), numbers[0], numbers[-1]])
	quit()
