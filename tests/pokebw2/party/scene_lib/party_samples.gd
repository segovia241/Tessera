class_name TPartySamples
extends RefCounted
## A fixed party for the party tests and captures: six Pokémon with different states (held item,
## status, fainted, shiny, hatched from an egg, a species without art).


static func party() -> TParty:
	var result: TParty = TParty.new()
	for pokemon: TPokemon in members():
		result.add(pokemon)
	return result


static func members() -> Array[TPokemon]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2012
	var list: Array[TPokemon] = []
	var charizard: TPokemon = _make("Charizard", 36, rng, "M")
	charizard.item = "charcoal"
	charizard.nature = "Adamant"
	charizard.markings = 0b010001
	charizard.experience += 1200
	charizard.moves = PackedStringArray(["flamethrower", "airslash", "dragonclaw", "roost"])
	charizard.restore_pp()
	charizard.move_pp[0] = 9
	list.append(charizard)
	var pikachu: TPokemon = _make("Pikachu", 22, rng, "F")
	pikachu.nickname = "Sparky"
	pikachu.shiny = true
	pikachu.status = "par"
	pikachu.hp = 5
	pikachu.ball = "ultraball"
	pikachu.pokerus = 0x30
	pikachu.ivs = {"hp": 31, "atk": 0, "def": 30, "spa": 27, "spd": 16, "spe": 31}
	pikachu.evs = {"hp": 4, "atk": 0, "def": 0, "spa": 252, "spd": 0, "spe": 252}
	list.append(pikachu)
	var garchomp: TPokemon = _make("Garchomp", 48, rng, "F")
	garchomp.hp = 0
	list.append(garchomp)
	var eevee: TPokemon = _make("Eevee", 12, rng, "F")
	eevee.egg_location = "Day Care"
	eevee.egg_date = "2012-10-07"
	eevee.met_location = "Aspertia City"
	eevee.met_date = "2012-10-12"
	eevee.ball = "pokeball"
	list.append(eevee)
	var lucario: TPokemon = _make("Lucario", 41, rng, "M")
	lucario.item = "lucarionite"
	lucario.hp = lucario.max_hp() / 3
	lucario.tera_type = "Fighting"
	list.append(lucario)
	var kyogre: TPokemon = _make("Kyogre", 70, rng, "N")
	kyogre.ball = "masterball"
	kyogre.hp = kyogre.max_hp() / 8
	kyogre.status = "slp"
	list.append(kyogre)
	return list


static func _make(species: String, level: int, rng: RandomNumberGenerator, gender: String) -> TPokemon:
	var pokemon: TPokemon = TPokemon.create(species, level, rng)
	pokemon.gender = gender
	pokemon.shiny = false
	pokemon.ot_name = "Nate"
	pokemon.ot_id = 31337
	pokemon.met_location = "Route 19"
	pokemon.met_date = "2012-10-07"
	pokemon.met_level = maxi(1, level - 9)
	pokemon.ball = "greatball"
	pokemon.hp = pokemon.max_hp()
	return pokemon
