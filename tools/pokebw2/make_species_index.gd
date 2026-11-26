extends SceneTree
## Writes the species index of the species graphics editor
## (`app/modules/pokebw2/species_graphics/species_index.json`): every species with a National Dex
## number, with its forms, from the battle dex. Loading 1500 species takes seconds; the editor reads
## this file instead.
##   godot --headless --path . -s res://tools/pokebw2/make_species_index.gd

const OUT: String = "res://app/modules/pokebw2/species_graphics/species_index.json"


func _initialize() -> void:
	var by_name: Dictionary[String, BattleSpecies] = {}
	for id: String in BattleDex.get_all_ids("species"):
		var species: BattleSpecies = BattleDex.get_species(id)
		if species != null and species.num > 0:
			by_name[species.name] = species
	var bases: Array[BattleSpecies] = []
	for species_name: String in by_name:
		var species: BattleSpecies = by_name[species_name]
		if species.base_species.is_empty() or species.base_species == species.name:
			bases.append(species)
	bases.sort_custom(func(a: BattleSpecies, b: BattleSpecies) -> bool: return a.num < b.num if a.num != b.num else a.name < b.name)
	var out: Array = []
	for base: BattleSpecies in bases:
		var forms: Array = [_form(base)]
		for forme_name: String in base.other_formes:
			if by_name.has(forme_name):
				forms.append(_form(by_name[forme_name]))
		var gmax: String = base.name + "-Gmax"
		if not base.can_gigantamax.is_empty() and by_name.has(gmax):
			forms.append(_form(by_name[gmax]))
		out.append({"name": base.name, "num": base.num, "forms": forms})
	var file: FileAccess = FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string(JSON.stringify(out, "", false))
	file.close()
	print("species index: %d species" % out.size())
	quit()


func _form(species: BattleSpecies) -> Dictionary:
	return {"name": species.name, "forme": species.forme, "gender": species.gender}
