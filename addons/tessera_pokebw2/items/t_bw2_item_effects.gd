class_name TBw2ItemEffects
extends RefCounted
## What Use does with a Black 2 / White 2 medicine on the map: the player picks a party member on
## the party screen and the item's effects (HP, status problems, reviving) are applied to it.
## Effects that need systems that do not exist yet (PP, EVs, level, evolution) are not handled, so
## the bag says those items cannot be used.
@warning_ignore_start("integer_division")

const SUPPORTED: PackedStringArray = ["hp_restore", "hp_restore_amount", "revive", "sleep_heal", "poison_heal", "burn_heal", "freeze_heal", "paralysis_heal", "confusion_heal", "infatuation_heal"]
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


## `TItemUse` handler: asks for a Pokémon and applies the medicine. True when it did something.
static func use_medicine(screen: TGameScreen, item: TItem) -> bool:
	var tree: SceneTree = screen.get_tree()
	var party: TParty = TParty.current()
	if party.is_empty():
		await TMessage.show(tree, str(TranslationServer.translate(KEY_NO_POKEMON)))
		return false
	var chooser: TGameScreen = screen.open(PARTY_SCREEN, {"mode": "choose", "prompt": KEY_PROMPT})
	if chooser == null:
		return false
	var chosen: Variant = await chooser.closed
	await tree.process_frame
	if not chosen is int:
		return false
	var pokemon: TPokemon = party.at(int(chosen))
	var text: String = apply(pokemon, item.effect_params)
	if text.is_empty():
		await TMessage.show(tree, str(TranslationServer.translate(KEY_NO_EFFECT)))
		return false
	party.changed.emit()
	await TMessage.show(tree, text)
	return true


## Applies a medicine's effects to one Pokémon. Returns the message of what happened, empty when
## it would have no effect (and then nothing changes).
static func apply(pokemon: TPokemon, effects: Dictionary) -> String:
	if pokemon == null or pokemon.egg:
		return ""
	var pokemon_name: String = pokemon.display_name()
	var max_hp: int = pokemon.max_hp()
	if effects.get("revive", false) == true:
		if not pokemon.is_fainted():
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
