extends TTest
## Regional evolutions by the region of the map (`TRegions`, `TBw2Evolution.REGION_FORMS_KEY`): with
## no region, or one that evolves no regional forms, the usual form; in a region of Alola or Galar,
## that region's form (as Sun and Moon, Sword and Shield), and only then.

const REGIONS: Dictionary = {"regions": [
	{"id": "kanto", "name": "Kanto", "maps": []},
	{"id": "alola", "name": "Alola", "maps": [], "evolution_forms": "Alola"},
	{"id": "galar", "name": "Galar", "maps": [], "evolution_forms": "Galar"}]}


func run() -> void:
	TGameBoot.ensure()
	TRegions.use(REGIONS)
	var cases: Array[Array] = [
		["", "Raichu", "Exeggutor", "Marowak", "Weezing", "Mr. Mime"],
		["kanto", "Raichu", "Exeggutor", "Marowak", "Weezing", "Mr. Mime"],
		["alola", "Raichu-Alola", "Exeggutor-Alola", "Marowak-Alola", "Weezing", "Mr. Mime"],
		["galar", "Raichu", "Exeggutor", "Marowak", "Weezing-Galar", "Mr. Mime-Galar"],
	]
	TBw2Evolution.night_override = 1
	for case: Array in cases:
		TRegions.current_override = str(case[0])
		var where: String = str(case[0]) if not str(case[0]).is_empty() else "no region"
		check_eq(TBw2Evolution.by_item(TPokemon.create("Pikachu", 20), "thunderstone"), str(case[1]), "%s: Pikachu with a Thunder Stone" % where)
		check_eq(TBw2Evolution.by_item(TPokemon.create("Exeggcute", 20), "leafstone"), str(case[2]), "%s: Exeggcute with a Leaf Stone" % where)
		check_eq(TBw2Evolution.by_level(TPokemon.create("Cubone", 28)), str(case[3]), "%s: Cubone at level 28 at night" % where)
		check_eq(TBw2Evolution.by_level(TPokemon.create("Koffing", 35)), str(case[4]), "%s: Koffing at level 35" % where)
		var mime: TPokemon = TPokemon.create("Mime Jr.", 32)
		check(mime.knows_move("mimic"), "%s: Mime Jr. knows Mimic at 32" % where)
		check_eq(TBw2Evolution.by_level(mime), str(case[5]), "%s: Mime Jr. knowing Mimic" % where)
	TBw2Evolution.night_override = 0
	TRegions.current_override = "alola"
	check_eq(TBw2Evolution.by_level(TPokemon.create("Cubone", 28)), "Marowak", "alola: Cubone by day is the usual Marowak (Alola's only at night)")
	TBw2Evolution.night_override = -1
	var dir: String = ProjectSettings.globalize_path(TSpeciesOverrides.DIR)
	var made_dir: bool = not DirAccess.dir_exists_absolute(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var file: FileAccess = FileAccess.open(dir.path_join("raichualola.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"evo_region": "Galar"}))
	file.close()
	BattleDex.forget()
	TBw2Evolution.night_override = -1
	for case: Array in [["alola", "Raichu"], ["galar", "Raichu-Alola"], ["kanto", "Raichu"]]:
		TRegions.current_override = str(case[0])
		check_eq(TBw2Evolution.by_item(TPokemon.create("Pikachu", 20), "thunderstone"), str(case[1]), "the project moves Raichu of Alola to Galar's region: %s" % case[0])
	file = FileAccess.open(dir.path_join("raichualola.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"evo_region": ""}))
	file.close()
	file = FileAccess.open(dir.path_join("raichu.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"evo_region": "Alola"}))
	file.close()
	BattleDex.forget()
	for case: Array in [["alola", "Raichu"], ["kanto", "Raichu-Alola"], ["", "Raichu-Alola"]]:
		TRegions.current_override = str(case[0])
		check_eq(TBw2Evolution.by_item(TPokemon.create("Pikachu", 20), "thunderstone"), str(case[1]), "swapped (Raichu only in Alola, Raichu of Alola anywhere): %s" % (case[0] if not str(case[0]).is_empty() else "no region"))
	DirAccess.remove_absolute(dir.path_join("raichualola.json"))
	DirAccess.remove_absolute(dir.path_join("raichu.json"))
	if made_dir:
		DirAccess.remove_absolute(dir)
		DirAccess.remove_absolute(dir.get_base_dir())
	BattleDex.forget()
	TRegions.current_override = "galar"
	check_eq(TBw2Evolution.by_item(TPokemon.create("Pikachu", 20), "thunderstone"), "Raichu", "without the files, Tessera's again")
	var alolan: TPokemon = TPokemon.create("Raichu-Alola", 30)
	check(alolan.display_name() == "Raichu" and alolan.species_name() == "Raichu-Alola", "Raichu of Alola with no nickname is called Raichu, as its species")
	alolan.nickname = "Sparky"
	check_eq(alolan.display_name(), "Sparky", "a nickname still wins")
	TRegions.current_override = ""
	TRegions.use({"regions": [{"id": "alola", "name": "Alola", "maps": ["res://maps/somewhere.tscn"], "evolution_forms": "Alola"}]})
	check_eq(str(TRegions.of_map("res://maps/somewhere.tscn").get("id", "")), "alola", "a map's region")
	check(TRegions.of_map("res://maps/elsewhere.tscn").is_empty(), "a map in no region")
	TRegions.forget()
