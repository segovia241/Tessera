class_name TBw2ItemEffects
extends RefCounted
## What Use does with a Black 2 / White 2 medicine on the map: the player picks a party member on
## the party screen and the item's effects (HP, status problems, reviving) are applied to it.
## A Rare Candy (`level_up`) raises its level as B2W2's party list does (`plist_item.c`): the level
## and the stats grow, "X grew to Lv. N!" with the level's fanfare over the held music (and without
## the recovery sound the other medicines play, `USE_SOUND`), the window
## of what each stat gained and then of the new stats (`TBw2LevelUpWindow`), the moves of that level
## (`TBw2MoveLearning`) and the evolution it has reached; an Exp. Candy gives experience and the levels
## it reaches (`exp_candy`). Neither goes past the level cap (`TBw2LevelCap`). Effects that need systems that do not
## exist yet (PP, EVs) are not handled, so the bag says those items cannot be used.
@warning_ignore_start("integer_division")

const LEVEL_UP: String = "level_up"
## The experience an Exp. Candy gives (`items_newer.json`: XS 100, S 800, M 3000, L 10000, XL 30000, as
## La Base de Sky's `EXPCANDY*` handlers).
const EXP_CANDY: String = "exp_candy"
const KEY_EXP_GAINED: StringName = &"BW2BAG_MSG_EXP_GAINED"
const FANFARE: String = "res://addons/tessera_pokebw2/audio/me/lvup.ogg"
## The sound of a medicine taking effect: pokeemerald's SE_USE_ITEM (the owner's choice over B2W2's
## SEQ_SE_RECOVERY; tools/pokeemerald/render_se_use_item.py). The party list plays its sound for
## every medicine but a Rare Candy (`plist_sys.c`).
const USE_SOUND: String = "res://addons/tessera_pokebw2/audio/se/emerald/use_item.ogg"
## Where the stats window shows, as the party list's (tile (1, 1) of the DS screen).
const WINDOW_AT: Vector2 = Vector2(16.0, 16.0)
const KEY_LEVEL_UP: StringName = &"BW2BAG_MSG_LEVEL_UP"
## How fast the HP bar of a plate fills when a medicine heals, and the shortest and longest it takes.
const HP_PER_SECOND: float = 60.0
const HP_TIME_MIN: float = 0.25
const HP_TIME_MAX: float = 1.2
const SUPPORTED: PackedStringArray = ["level_up", "hp_restore", "hp_restore_amount", "revive", "sleep_heal", "poison_heal", "burn_heal", "freeze_heal", "paralysis_heal", "confusion_heal", "infatuation_heal"]
const STATUS_HEALS: Dictionary[String, PackedStringArray] = {
	"sleep_heal": ["slp"],
	"poison_heal": ["psn", "tox"],
	"burn_heal": ["brn"],
	"freeze_heal": ["frz"],
	"paralysis_heal": ["par"],
}
const AMOUNT_FULL: int = 255
const AMOUNT_HALF: int = 254
const AMOUNT_QUARTER: int = 253
const PARTY_SCREEN: StringName = &"party"
const KEY_PROMPT: String = "BW2BAG_PROMPT_USE_ON"
const KEY_NO_POKEMON: StringName = &"BW2BAG_MSG_NO_POKEMON"
const KEY_NO_EFFECT: StringName = &"BW2BAG_MSG_NO_EFFECT"
const KEY_HP: StringName = &"BW2BAG_MSG_HP_RESTORED"
const KEY_CURED: StringName = &"BW2BAG_MSG_CURED"
const KEY_REVIVED: StringName = &"BW2BAG_MSG_REVIVED"
const KEY_GIVE_PROMPT: String = "BW2BAG_PROMPT_GIVE_TO"
const KEY_GIVEN: StringName = &"BW2BAG_MSG_GIVEN"
const KEY_SWAP_ASK: StringName = &"BW2BAG_MSG_SWAP_ASK"
const KEY_SWAPPED: StringName = &"BW2BAG_MSG_SWAPPED"
const KEY_EGG: StringName = &"BW2BAG_MSG_EGG_CANNOT_HOLD"
const KEY_BAG_FULL: StringName = &"PARTY_MSG_BAG_FULL"


static func register() -> void:
	TItemUse.register(TBw2Items.EFFECT_MEDICINE, use_medicine)
	TItemUse.set_give_handler(give_to_pokemon)


## `TItemUse` give handler (Give in the bag): asks for a Pokémon on the party screen and gives it
## the item, switching with the one it holds when the player agrees. True when it was given.
static func give_to_pokemon(screen: TGameScreen, item: TItem) -> bool:
	var tree: SceneTree = screen.get_tree()
	var party: TParty = TParty.current()
	if party.is_empty():
		await TMessage.show(tree, str(TranslationServer.translate(KEY_NO_POKEMON)))
		return false
	var chooser: TGameScreen = screen.open(PARTY_SCREEN, {"mode": "choose", "prompt": KEY_GIVE_PROMPT})
	if chooser == null:
		return false
	var chosen: Variant = await chooser.closed
	await tree.process_frame
	if not chosen is int:
		return false
	var pokemon: TPokemon = party.at(int(chosen))
	if pokemon == null:
		return false
	if pokemon.egg:
		await TMessage.show(tree, str(TranslationServer.translate(KEY_EGG)))
		return false
	var values: Dictionary = {"name": pokemon.display_name(), "item": item.display_name(), "previous": pokemon.item_name()}
	if pokemon.item.is_empty():
		pokemon.item = String(item.id)
		party.changed.emit()
		await TMessage.show(tree, str(TranslationServer.translate(KEY_GIVEN)).format(values))
		return true
	var swap: bool = await TMessage.ask(tree, str(TranslationServer.translate(KEY_SWAP_ASK)).format(values))
	if not swap:
		return false
	if not TBw2Items.store(pokemon.item):
		await TMessage.show(tree, str(TranslationServer.translate(KEY_BAG_FULL)).format({"item": values["previous"]}))
		return false
	pokemon.item = String(item.id)
	party.changed.emit()
	await TMessage.show(tree, str(TranslationServer.translate(KEY_SWAPPED)).format(values))
	return true


## `TItemUse` handler: the party screen opens to pick a Pokémon and stays open while the medicine
## works on it, as B2W2's party list in its item mode and Essentials' `pbUseItem`: the HP bar fills
## on its plate, the message says what happened, and with more of the item left another Pokémon
## can be picked; after the last one the screen closes. The item leaves the bag here, one
## per use, so this returns false and the bag takes nothing more.
static func use_medicine(screen: TGameScreen, item: TItem) -> bool:
	var tree: SceneTree = screen.get_tree()
	var party: TParty = TParty.current()
	if party.is_empty():
		await TMessage.show(tree, str(TranslationServer.translate(KEY_NO_POKEMON)))
		return false
	var chooser: TGameScreen = screen.open(PARTY_SCREEN, {"mode": "choose", "prompt": KEY_PROMPT, "on_choose": use_on.bind(item)})
	if chooser == null:
		return false
	await chooser.closed
	await tree.process_frame
	return false


## The party screen's `on_choose` of a medicine: uses `item` on the Pokémon picked. True while there
## is more of the item to use.
static func use_on(chooser: TPartyScreen, index: int, item: TItem) -> bool:
	var tree: SceneTree = chooser.get_tree()
	var pokemon: TPokemon = chooser.pokemon_at(index)
	var used: bool = false
	if item.effect_params.get(LEVEL_UP, false) == true:
		used = await level_up(chooser, pokemon)
	elif item.effect_params.has(EXP_CANDY):
		used = await exp_candy(chooser, pokemon, int(item.effect_params[EXP_CANDY]))
	else:
		var before: int = pokemon.hp if pokemon != null else 0
		var text: String = apply(pokemon, item.effect_params)
		if text.is_empty():
			await TMessage.show(tree, str(TranslationServer.translate(KEY_NO_EFFECT)))
		else:
			used = true
			TAudio.play_ui(load(USE_SOUND) as AudioStream if ResourceLoader.exists(USE_SOUND) else null)
			var plate: TPartyPlate = chooser.plate_at(index)
			if plate != null and pokemon.hp != before:
				await plate.animate_hp(before, pokemon.hp, clampf(absf(pokemon.hp - before) / HP_PER_SECOND, HP_TIME_MIN, HP_TIME_MAX))
			chooser.refresh()
			TParty.current().changed.emit()
			await TMessage.show(tree, text)
	if not used:
		return true
	if item.consumable:
		TBag.current().remove(item.id)
	return TBag.current().count(item.id) > 0


## A Rare Candy on `pokemon`: one level more, with everything a level brings. False (and "It won't
## have any effect.") for an egg or at the top level; false with the level cap's message at the cap
## (`TBw2LevelCap`).
static func level_up(screen: TGameScreen, pokemon: TPokemon) -> bool:
	var tree: SceneTree = screen.get_tree()
	if pokemon == null or pokemon.egg or pokemon.level >= TPokemon.MAX_LEVEL:
		await TMessage.show(tree, str(TranslationServer.translate(KEY_NO_EFFECT)))
		return false
	if TBw2LevelCap.is_capped(pokemon):
		await TMessage.show(tree, TBw2LevelCap.refusal(pokemon))
		return false
	await _grow(screen, pokemon, pokemon.level + 1, -1)
	return true


## An Exp. Candy on `pokemon`: `amount` experience (La Base de Sky's `pbGainExpFromExpCandy`, one
## candy at a time), "X gained N Exp. Points!", and the levels it reaches as a Rare Candy gives them.
## The level cap cuts the amount; at the cap the candy is not used and the cap's message shows.
static func exp_candy(screen: TGameScreen, pokemon: TPokemon, amount: int) -> bool:
	var tree: SceneTree = screen.get_tree()
	if pokemon == null or pokemon.egg or pokemon.level >= TPokemon.MAX_LEVEL:
		await TMessage.show(tree, str(TranslationServer.translate(KEY_NO_EFFECT)))
		return false
	var gain: int = mini(TBw2LevelCap.limit_gain(pokemon, amount), pokemon.experience_at(TPokemon.MAX_LEVEL) - pokemon.experience)
	if gain <= 0:
		await TMessage.show(tree, TBw2LevelCap.refusal(pokemon))
		return false
	var total: int = pokemon.experience + gain
	await TMessage.show(tree, str(TranslationServer.translate(KEY_EXP_GAINED)).format({"name": pokemon.display_name(), "amount": gain}))
	var reached: int = TPokemonGrowth.level_for(pokemon.growth_curve(), total)
	if reached > pokemon.level:
		await _grow(screen, pokemon, reached, total)
	else:
		pokemon.experience = total
		TParty.current().changed.emit()
		if screen is TPartyScreen:
			(screen as TPartyScreen).refresh()
	return true


## `pokemon` grows to `new_level` (`experience`, or the level's start when -1): the level's fanfare
## and message, the stats window, the moves of every level passed and the evolution it reached.
static func _grow(screen: TGameScreen, pokemon: TPokemon, new_level: int, experience: int) -> void:
	var tree: SceneTree = screen.get_tree()
	var before: Dictionary[String, int] = pokemon.stats()
	var fainted: bool = pokemon.is_fainted()
	var learnset: Dictionary = TBw2WildSetup.learnset_after(pokemon)
	var learned: Array = []
	for level: int in range(pokemon.level + 1, new_level + 1):
		learned.append_array(learnset.get(str(level), []) as Array)
	pokemon.set_level(new_level)
	pokemon.experience = experience if experience >= 0 else pokemon.experience_at(pokemon.level)
	var after: Dictionary[String, int] = pokemon.stats()
	if fainted and not pokemon.dead:
		pokemon.hp = clampi(after["hp"] - before["hp"], 1, after["hp"])
		pokemon.status = ""
	TParty.current().changed.emit()
	if screen is TPartyScreen:
		(screen as TPartyScreen).refresh()
	var fanfare: AudioStreamPlayer = _play_fanfare(screen)
	await TMessage.show(tree, str(TranslationServer.translate(KEY_LEVEL_UP)).format({"name": pokemon.display_name(), "level": pokemon.level}))
	while fanfare != null and is_instance_valid(fanfare) and fanfare.playing:
		await tree.process_frame
	if fanfare != null and is_instance_valid(fanfare):
		fanfare.queue_free()
	TMapMusic.set_paused(false)
	var holder: Node = TGameScreens.top()
	if holder == null and is_instance_valid(screen):
		holder = screen
	if holder == null:
		holder = tree.root
	await TBw2LevelUpWindow.run(holder, WINDOW_AT, before, after)
	for move: Variant in learned:
		await TBw2MoveLearning.learn(tree, pokemon, String(move))
	var target: String = TBw2Evolution.by_level(pokemon)
	if not target.is_empty():
		await TBw2EvolutionScreen.play(tree, pokemon, target)
	TParty.current().changed.emit()
	if screen is TPartyScreen:
		(screen as TPartyScreen).refresh()


## The level's fanfare (SEQ_ME_LVUP) over the held music, as the party list's messages play it.
static func _play_fanfare(screen: TGameScreen) -> AudioStreamPlayer:
	var stream: AudioStream = load(FANFARE) as AudioStream if ResourceLoader.exists(FANFARE) else null
	if stream == null:
		return null
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = TMapMusic.BUS if AudioServer.get_bus_index(TMapMusic.BUS) >= 0 else &"Master"
	player.stream = stream
	screen.add_child(player)
	TMapMusic.set_paused(true)
	player.play()
	return player


## Applies a medicine's effects to one Pokémon. Returns the message of what happened, empty when
## it would have no effect (and then nothing changes).
static func apply(pokemon: TPokemon, effects: Dictionary) -> String:
	if pokemon == null or pokemon.egg:
		return ""
	var pokemon_name: String = pokemon.display_name()
	var max_hp: int = pokemon.max_hp()
	if effects.get("revive", false) == true:
		if not pokemon.is_fainted() or not TBw2Nuzlocke.can_revive(pokemon):
			return ""
		pokemon.hp = clampi(_amount(int(effects.get("hp_restore_amount", AMOUNT_FULL)), max_hp), 1, max_hp)
		pokemon.status = ""
		return str(TranslationServer.translate(KEY_REVIVED)).format({"name": pokemon_name})
	if pokemon.is_fainted():
		return ""
	var healed: int = 0
	if effects.get("hp_restore", false) == true and pokemon.hp < max_hp:
		var before: int = pokemon.hp
		pokemon.hp = mini(max_hp, before + _amount(int(effects.get("hp_restore_amount", 0)), max_hp))
		healed = pokemon.hp - before
	var cured: bool = false
	for effect: String in STATUS_HEALS:
		if effects.get(effect, false) == true and STATUS_HEALS[effect].has(pokemon.status):
			pokemon.status = ""
			cured = true
	if healed > 0:
		return str(TranslationServer.translate(KEY_HP)).format({"name": pokemon_name, "amount": healed})
	if cured:
		return str(TranslationServer.translate(KEY_CURED)).format({"name": pokemon_name})
	return ""


static func _amount(value: int, max_hp: int) -> int:
	match value:
		AMOUNT_FULL:
			return max_hp
		AMOUNT_HALF:
			return maxi(1, max_hp / 2)
		AMOUNT_QUARTER:
			return maxi(1, max_hp / 4)
	return value
