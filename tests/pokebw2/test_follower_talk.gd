extends TTest


func run() -> void:
	TGameBoot.ensure()
	var pokemon: TPokemon = TPokemon.create("Tepig", 10)
	pokemon.status = "psn"
	check(_is(pokemon, TBw2WildEmote.POISON, "FOLLOWER_POISONED"), "poisoned: the poison balloon")
	pokemon.status = "slp"
	check(_is(pokemon, TBw2WildEmote.ELLIPSIS, "FOLLOWER_ASLEEP"), "asleep: dozing off")
	pokemon.status = "par"
	check(_is(pokemon, TBw2WildEmote.WORRY, "FOLLOWER_PARALYZED"), "paralysed: worried")
	pokemon.status = ""
	pokemon.hp = 1
	check(_is(pokemon, TBw2WildEmote.ELLIPSIS, "FOLLOWER_TIRED"), "low HP: tired")
	pokemon.hp = pokemon.max_hp()
	pokemon.friendship = 255
	var love: Dictionary = TBw2FollowerTalk.mood(pokemon)
	check(love["balloon"] == TBw2WildEmote.HEART and love["hop"], "great friendship: a heart and a hop")
	pokemon.friendship = 160
	check(TBw2FollowerTalk.mood(pokemon, 0.2)["hop"] and TBw2FollowerTalk.mood(pokemon, 0.8)["balloon"] == TBw2WildEmote.NOTE, "good friendship: happy and hops, or hums")
	pokemon.friendship = 10
	check(_is(pokemon, TBw2WildEmote.ANNOYED, "FOLLOWER_UNFRIENDLY"), "low friendship: annoyed")
	pokemon.friendship = TPokemon.DEFAULT_FRIENDSHIP
	check(_is(pokemon, TBw2WildEmote.SMILE, "FOLLOWER_FINE"), "otherwise it looks at you")
	check(tr(&"FOLLOWER_POISONED").format({"name": "Tepig"}) == "Tepig is shivering with the effects of being poisoned.", "the texts are translated")


func _is(pokemon: TPokemon, balloon: int, key: String) -> bool:
	var how: Dictionary = TBw2FollowerTalk.mood(pokemon)
	return how["balloon"] == balloon and how["key"] == key
