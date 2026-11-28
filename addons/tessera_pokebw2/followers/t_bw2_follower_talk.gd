class_name TBw2FollowerTalk
extends RefCounted
## Talking to a party Pokémon that follows the player, as HeartGold and SoulSilver (Black 2 and White 2
## have no followers): it turns to the player, cries, sometimes hops, shows a balloon of how it is
## and says it. The follower's event runs `SCRIPT` (`lock`, `faceplayer`, `followertalk`,
## `release`); `followertalk` plays the rest and waits for it.
##
## What it shows, the first that applies (`mood`):
## - a status: poisoned (poison balloon), burned, paralysed or frozen (worried), asleep ("…");
## - low HP (a third or less): tired ("…");
## - friendship (0..255): 220+ cuddles up (heart, hops), 150+ happy (happy or a tune, hops half the
##   time), under 50 unfriendly (annoyed), else it looks at you (smile).

const SCRIPT: String = "res://addons/tessera_pokebw2/followers/follower.pks:FollowerTalk"
const LOVE_FRIENDSHIP: int = 220
const HAPPY_FRIENDSHIP: int = 150
const LOW_FRIENDSHIP: int = 50
const TIRED_HP: float = 1.0 / 3.0


## How `pokemon` is: {"balloon": emote sheet index, "key": translation key ({name}), "hop": bool}.
## `roll` (0..1) picks between the moods that have two ways.
static func mood(pokemon: TPokemon, roll: float = randf()) -> Dictionary:
	match pokemon.status:
		"psn", "tox":
			return _mood(TBw2WildEmote.POISON, "FOLLOWER_POISONED")
		"brn":
			return _mood(TBw2WildEmote.WORRY, "FOLLOWER_BURNED")
		"par":
			return _mood(TBw2WildEmote.WORRY, "FOLLOWER_PARALYZED")
		"frz":
			return _mood(TBw2WildEmote.WORRY, "FOLLOWER_FROZEN")
		"slp":
			return _mood(TBw2WildEmote.ELLIPSIS, "FOLLOWER_ASLEEP")
	if pokemon.max_hp() > 0 and float(pokemon.hp) <= float(pokemon.max_hp()) * TIRED_HP:
		return _mood(TBw2WildEmote.ELLIPSIS, "FOLLOWER_TIRED")
	if pokemon.friendship >= LOVE_FRIENDSHIP:
		return _mood(TBw2WildEmote.HEART, "FOLLOWER_LOVE", true)
	if pokemon.friendship >= HAPPY_FRIENDSHIP:
		if roll < 0.5:
			return _mood(TBw2WildEmote.HAPPY, "FOLLOWER_HAPPY", true)
		return _mood(TBw2WildEmote.NOTE, "FOLLOWER_HUMMING")
	if pokemon.friendship < LOW_FRIENDSHIP:
		return _mood(TBw2WildEmote.ANNOYED, "FOLLOWER_UNFRIENDLY")
	return _mood(TBw2WildEmote.SMILE, "FOLLOWER_FINE")


static func _mood(balloon: int, key: String, hop: bool = false) -> Dictionary:
	return {"balloon": balloon, "key": key, "hop": hop}


static func register() -> void:
	TScript.register("followertalk", talk_command)


## `followertalk`: the follower being talked to cries, hops when glad, shows its balloon and says
## how it is; the script waits until the player closes the text.
static func talk_command(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	var node: TesseraActor = ctx.target if ctx != null else null
	var followers: TFollowers = TFollowers.of(ctx.map) if ctx != null and ctx.map != null else null
	var pokemon: TPokemon = followers.key_of(node) as TPokemon if followers != null and node != null else null
	if pokemon == null:
		return null
	var done: Array[bool] = [false]
	_play(ctx.map, node, pokemon, done)
	return func() -> bool: return done[0]


static func _play(map: TesseraMap, node: TesseraActor, pokemon: TPokemon, done: Array[bool]) -> void:
	var how: Dictionary = mood(pokemon)
	TBw2Cries.play(pokemon.species)
	if bool(how["hop"]) and node.actor != null and map.world != null:
		map.world.force_step(node.actor, node.actor.facing, TMotion.JUMP_IN_PLACE)
	var tree: SceneTree = map.get_tree()
	var balloon: TBw2WildEmote = TBw2WildEmote.show_balloon(node, int(how["balloon"]))
	while is_instance_valid(balloon) and is_instance_valid(map):
		await tree.process_frame
	if is_instance_valid(map):
		await TMessage.show(tree, TranslationServer.translate(StringName(str(how["key"]))).format({"name": pokemon.display_name()}))
	done[0] = true
