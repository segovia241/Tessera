extends TTest
## The forms a wild Pokémon can have (`TBw2WildPokemon.wild_forms`, `can_be_wild`): no Mega, Primal,
## Gigantamax, Totem or battle-only form; a slot's random form picks among those only, and a slot of a
## regional form gives that form.


func run() -> void:
	TGameBoot.ensure()
	check_eq(TBw2WildPokemon.wild_forms("Charizard"), PackedStringArray(["Charizard"]), "Charizard: no Mega or Gigantamax in the wild")
	check_eq(TBw2WildPokemon.wild_forms("Zorua"), PackedStringArray(["Zorua", "Zorua-Hisui"]), "Zorua: itself and Zorua of Hisui")
	check_eq(TBw2WildPokemon.wild_forms("Zorua-Hisui"), PackedStringArray(["Zorua", "Zorua-Hisui"]), "the same from the form")
	check(TBw2WildPokemon.wild_forms("Deerling").size() == 4, "Deerling's four seasons")
	check(not TBw2WildPokemon.wild_forms("Raticate").has("Raticate-Alola-Totem") and TBw2WildPokemon.wild_forms("Raticate").has("Raticate-Alola"), "Raticate: Alola's, not its Totem")
	check(not TBw2WildPokemon.wild_forms("Aegislash").has("Aegislash-Blade"), "Aegislash: not its battle-only Blade form")
	check(not TBw2WildPokemon.wild_forms("Groudon").has("Groudon-Primal"), "Groudon: not Primal")
	var seen: Dictionary[String, int] = {}
	var deer: Dictionary[String, int] = {}
	var random_charizard: TBw2EncounterSlot = TBw2EncounterSlot.make("Charizard", 30, 30, TBw2EncounterSlot.FORM_RANDOM)
	var random_deerling: TBw2EncounterSlot = TBw2EncounterSlot.make("Deerling", 30, 30, TBw2EncounterSlot.FORM_RANDOM)
	for i: int in 200:
		var rng: TBw2EncounterRandom = TBw2EncounterRandom.new(i * 7919 + 1)
		var param: TBw2WildPokemon.Param = TBw2WildPokemon._from_slot(random_charizard, rng)
		seen[param.species] = seen.get(param.species, 0) + 1
		param = TBw2WildPokemon._from_slot(random_deerling, rng)
		deer[param.species] = deer.get(param.species, 0) + 1
	check_eq(seen.keys(), ["Charizard"], "a random form of Charizard is always Charizard")
	check(deer.size() == 4, "a random form of Deerling: its four seasons (%s)" % [deer])
	var hisui: TBw2WildPokemon.Param = TBw2WildPokemon._from_slot(TBw2EncounterSlot.make("Zorua-Hisui", 20, 20), TBw2EncounterRandom.new(5))
	check_eq(hisui.species, "Zorua-Hisui", "a slot of Zorua of Hisui gives Zorua of Hisui")
