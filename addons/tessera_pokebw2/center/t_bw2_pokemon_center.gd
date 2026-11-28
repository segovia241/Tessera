class_name TBw2PokemonCenter
extends RefCounted
## Script commands of Pokémon Centers and battles' outcomes:
## - `dofieldeffect(FLDEFF_POKECENTER_HEAL)`: the map's `TBw2HealMachine` heals (balls for the party,
##   the jingle, the `TBw2HealMonitor` showing the party); `waitfieldeffect(FLDEFF_POKECENTER_HEAL)`
##   waits for it. The party is handed over: the Pokémon that follow the player go in
##   (`TFollowers.withdraw`) until `special(HealPlayerParty)` gives them back. Other field effects
##   do nothing.
## - `battlecanlose`: the next battle may be lost without blacking out (`TBw2WildBattle.next_can_lose`).
## The nurse's script (the template's `pokemon_center_nurse`) heals with `special(HealPlayerParty)`,
## which also makes the center the respawn point.

const FLDEFF_POKECENTER_HEAL: int = 4


static func register() -> void:
	TScript.register_constant("FLDEFF_POKECENTER_HEAL", FLDEFF_POKECENTER_HEAL)
	TScript.register("dofieldeffect", do_field_effect)
	TScript.register("waitfieldeffect", wait_field_effect)
	TScript.register("battlecanlose", battle_can_lose)


static func machine(map: TesseraMap) -> TBw2HealMachine:
	if map == null:
		return null
	for node: Node in map.find_children("*", "TBw2HealMachine", true, false):
		return node as TBw2HealMachine
	return null


static func do_field_effect(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	if int(TScript.value(TScriptCommands.arg(a, 0))) != FLDEFF_POKECENTER_HEAL:
		return null
	var line: TFollowers = TFollowers.of(ctx.map)
	if line != null:
		line.withdraw()
	var found: TBw2HealMachine = machine(ctx.map)
	if found == null:
		return null
	found.play(TParty.current().size())
	return null


static func wait_field_effect(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	if int(TScript.value(TScriptCommands.arg(a, 0))) != FLDEFF_POKECENTER_HEAL:
		return null
	var found: TBw2HealMachine = machine(ctx.map)
	if found == null:
		return null
	return found.is_done


static func battle_can_lose(_ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	TBw2WildBattle.next_can_lose = true
	return null
