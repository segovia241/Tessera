class_name TBw2PartyScript
extends RefCounted
## The party's script commands, with NoomEngine's arguments (`nova_script/runtime/pks_commands.gd`):
## `givemon(SPECIES, LEVEL[, ITEM])` (VAR_RESULT 0 when it joined the party, 2 when there was no
## room: there is no PC yet), `getpartysize`, `teachmove(SLOT, MOVE[, FORGET])` (learns it when there
## is room, or in place of the move FORGET (0..3) when it knows four, a Tessera addition until there
## is a screen to choose; VAR_RESULT 1 when learned) and the special `ChangePokemonNickname` (the
## nickname of the party Pokémon in VAR_0x8004, as pokeemerald). They replace the runtime's stubs.

const GIVEN_TO_PARTY: int = 0
const CANT_GIVE: int = 2
const SPECIES_PREFIX: String = "SPECIES_"
const MOVE_PREFIX: String = "MOVE_"
const NICKNAME_SLOT_VAR: String = "VAR_0x8004"


static func register() -> void:
	TScript.register("givemon", give_mon)
	TScript.register("getpartysize", get_party_size)
	TScript.register("teachmove", teach_move)
	TScript.register_special("ChangePokemonNickname", change_nickname)


## A species name or id from a script argument: `SPECIES_AZUMARILL`, `azumarill` or `"Azumarill"`.
static func species_of(ctx: TScriptContext, argument: String) -> String:
	var text: String = TScriptCommands.text_of(ctx, argument).strip_edges()
	var id: String = BattleUtils.to_id(text.trim_prefix(SPECIES_PREFIX))
	return id if BattleDex.get_species(id) != null else ""


## A move id from a script argument: `MOVE_SURF`, `surf` or `"Surf"`.
static func move_of(ctx: TScriptContext, argument: String) -> String:
	var text: String = TScriptCommands.text_of(ctx, argument).strip_edges()
	var id: String = BattleUtils.to_id(text.trim_prefix(MOVE_PREFIX))
	return id if BattleDex.get_move(id) != null else ""


static func give_mon(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_var(TScript.RESULT, CANT_GIVE)
	var species: String = species_of(ctx, TScriptCommands.arg(a, 0))
	if species.is_empty():
		ctx.fail("givemon: there is no species '%s'" % TScriptCommands.arg(a, 0))
		return null
	var pokemon: TPokemon = TPokemon.create(species, TScript.value(TScriptCommands.arg(a, 1, "5")))
	var held: String = TScriptCommands.arg(a, 2)
	if pokemon != null and not held.is_empty() and held != "ITEM_NONE":
		var item_id: StringName = TItems.find(held)
		if item_id == &"":
			ctx.fail("givemon: there is no item '%s'" % held)
		else:
			pokemon.item = String(item_id)
	if pokemon != null:
		pokemon = TBw2Randomizer.gift(pokemon, ctx.map.scene_file_path if ctx.map != null else "")
	if pokemon != null and TParty.current().add(pokemon):
		TBw2Pokedex.shared().register_owned(pokemon)
		TScript.set_var(TScript.RESULT, GIVEN_TO_PARTY)
	return null


static func get_party_size(_ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	TScript.set_var(TScript.RESULT, TParty.current().size())
	return null


static func teach_move(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_var(TScript.RESULT, 0)
	var party: TParty = TParty.current()
	var slot: int = TScript.value(TScriptCommands.arg(a, 0))
	var move: String = move_of(ctx, TScriptCommands.arg(a, 1))
	if not party.has_index(slot) or move.is_empty():
		ctx.fail("teachmove: no Pokémon in slot %d or no move '%s'" % [slot, TScriptCommands.arg(a, 1)])
		return null
	var pokemon: TPokemon = party.at(slot)
	var forget: int = TScript.value(TScriptCommands.arg(a, 2, "-1"))
	if pokemon.knows_move(move) or not pokemon.learn_move(move, forget):
		return null
	TScript.set_var(TScript.RESULT, 1)
	party.changed.emit()
	return null


## The special: opens the text entry for the nickname of the party Pokémon in VAR_0x8004 and waits.
static func change_nickname(ctx: TScriptContext) -> Variant:
	var party: TParty = TParty.current()
	var slot: int = TScript.get_var(NICKNAME_SLOT_VAR)
	if not party.has_index(slot):
		if ctx != null:
			ctx.fail("ChangePokemonNickname: no Pokémon in slot %d" % slot)
		return null
	if ctx == null or ctx.immediate or ctx.tree() == null:
		return null
	TMessage.close()
	return TScreenScript.wait(ctx, TBw2NameInput.ask_nickname(ctx.tree(), party.at(slot)), store_nickname.bind(party.at(slot)))


static func store_nickname(result: Variant, pokemon: TPokemon) -> void:
	if result is String:
		pokemon.nickname = "" if String(result) == pokemon.species_name() else String(result)
		TParty.current().changed.emit()
