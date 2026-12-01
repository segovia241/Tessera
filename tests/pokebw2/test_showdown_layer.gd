extends TTest
## The Showdown layer (`TShowdownLayer`, species/showdown_layer.json): PokéAPI names to Showdown's,
## what it keeps (Gigantamax moves, who cannot Dynamax, tags, Tera Types, the forms PokéAPI lacks)
## and not (what PokéAPI has newer), its overrides replacing PokéAPI's values or taking them away,
## and a key the layer adds that Tessera does not know reaching the battle simulator's data
## untouched (how a new Showdown mechanic goes in).


func run() -> void:
	TShowdownLayer.forget()
	check_eq(TShowdownLayer.species_name("nidoran-f", "Nidoran♀"), "Nidoran-F", "a species name from the layer")
	check_eq(TShowdownLayer.species_name("bulbasaur", "Bulbasaur"), "Bulbasaur", "else PokéAPI's English name")
	check_eq(TShowdownLayer.showdown_name("charizard-mega-x", "charizard", "Charizard", false), "Charizard-Mega-X", "a form: species and suffix in title case")
	check_eq(TShowdownLayer.showdown_name("mr-mime-galar", "mr-mime", "Mr. Mime", false), "Mr. Mime-Galar", "with the species' own name")
	check_eq(TShowdownLayer.showdown_name("aegislash-shield", "aegislash", "Aegislash", true), "Aegislash", "a default variety is the species")
	check_eq(TShowdownLayer.showdown_name("necrozma-dusk", "necrozma", "Necrozma", false), "Necrozma-Dusk-Mane", "a form the layer names")
	check_eq(TShowdownLayer.showdown_name("minior-orange-meteor", "minior", "Minior", false), "", "one Tessera does not use")
	check_eq(TShowdownLayer.overrides("charizard").get("canGigantamax"), "G-Max Wildfire", "the Gigantamax move kept")
	check(bool(TShowdownLayer.overrides("zacian").get("cannotDynamax", false)), "who cannot Dynamax kept")
	check((TShowdownLayer.overrides("nihilego").get("tags", []) as Array).has("Ultra Beast"), "Showdown's tags kept")
	check_eq(TShowdownLayer.overrides("ogerpon").get("requiredTeraType"), "Grass", "Ogerpon's Tera Type kept")
	check(TShowdownLayer.overrides("dialgaorigin").get("weightkg") == null, "but not what PokéAPI has newer (Dialga-Origin's weight)")
	check(TShowdownLayer.own().has("ogerponwellspringtera") and TShowdownLayer.own().has("alcremierubycream"), "the forms PokéAPI lacks kept whole")
	var merged: Dictionary = TShowdownLayer.apply("pikachurockstar", {"name": "Pikachu-Rock-Star", "abilities": {"0": "Static", "H": "Lightning Rod"},
		"eggGroups": ["Field", "Fairy"]})
	check(merged["abilities"] == {"0": "Lightning Rod"} and merged["eggGroups"] == ["Undiscovered"],
		"Showdown's value replaces PokéAPI's whole: Pikachu in a costume (%s %s)" % [merged["abilities"], merged["eggGroups"]])
	var stub_null: Dictionary = TShowdownLayer.data().duplicate(true)
	(stub_null["overrides"] as Dictionary)["bulbasaur"] = {"tags": null}
	TShowdownLayer._data = stub_null
	check(not TShowdownLayer.apply("bulbasaur", {"name": "Bulbasaur", "tags": ["Mythical"]}).has("tags"), "null takes a key away")
	TShowdownLayer.forget()
	var stub: Dictionary = TShowdownLayer.data().duplicate(true)
	(stub["overrides"] as Dictionary)["pikachu"] = {"newMechanic": {"power": 2}}
	TShowdownLayer._data = stub
	var raw: Dictionary = TShowdownLayer.apply("pikachu", {"num": 25, "name": "Pikachu", "types": ["Electric"],
		"baseStats": {"hp": 35, "atk": 55, "def": 40, "spa": 50, "spd": 50, "spe": 90}, "abilities": {"0": "Static"}})
	var species: BattleSpecies = BattleSpecies.new()
	var ref: Callable = func(table: String, value: Variant) -> Variant:
		if table == "types":
			return BattleDex.get_type(str(value))
		return BattleDex.get_ability(str(value))
	BattleDexSchema.to_resource("species", "pikachu", raw, species, {}, ref)
	check(species.get_type_names() == ["Electric"] and species.base_stats["spe"] == 90, "the entry becomes a species")
	check_eq(species.extra.get("newMechanic"), {"power": 2}, "a key Tessera does not know is kept")
	check_eq(BattleDexSchema.to_showdown("species", species).get("newMechanic"), {"power": 2}, "and reaches the simulator's data as it was")
	TShowdownLayer.forget()
