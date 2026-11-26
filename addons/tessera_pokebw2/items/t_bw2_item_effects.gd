class_name TBw2ItemEffects
extends RefCounted
## What Use does with a Black 2 / White 2 medicine on the map: the player picks a party member on
## the party screen and the item's effects (HP, status problems, reviving) are applied to it.
## Effects that need systems that do not exist yet (PP, EVs, level, evolution) are not handled, so
## the bag says those items cannot be used.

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


static func register() -> void:
	TItemUse.register(TBw2Items.EFFECT_MEDICINE, use_medicine)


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
