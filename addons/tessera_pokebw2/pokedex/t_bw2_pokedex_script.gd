class_name TBw2PokedexScript
extends RefCounted
## The Pokédex's script commands and what fills it from battles:
## - `setdexseen(SPECIES)`, `setdexcaught(SPECIES)`: mark a species seen, or seen and owned;
## - `checkdexseen(SPECIES)`, `checkdexcaught(SPECIES)`: VAR_RESULT 1 when it is, else 0;
## - `getdexseen`, `getdexcaught`: how many species are seen or owned, in VAR_RESULT.
## A species is `SPECIES_PIKACHU`, `pikachu` or `"Pikachu"`. The battles' `foe_seen` and
## `foe_defeated` (`TBw2BattleEvents`) are recorded here.


static func register() -> void:
	TScript.register("setdexseen", set_seen)
	TScript.register("setdexcaught", set_caught)
	TScript.register("checkdexseen", check_seen)
	TScript.register("checkdexcaught", check_caught)
	TScript.register("getdexseen", get_seen)
	TScript.register("getdexcaught", get_caught)
	var events: TBw2BattleEvents = TBw2BattleEvents.events()
	if not events.foe_seen.is_connected(_on_foe_seen):
		events.foe_seen.connect(_on_foe_seen)
	if not events.foe_defeated.is_connected(_on_foe_defeated):
		events.foe_defeated.connect(_on_foe_defeated)


static func _on_foe_seen(species: String, gender: String, shiny: bool, _battle: RefCounted) -> void:
	TBw2Pokedex.shared().register_seen(species, gender, shiny)


static func _on_foe_defeated(species: String, _battle: RefCounted) -> void:
	TBw2Pokedex.shared().register_defeated(species)


static func _species(ctx: TScriptContext, a: PackedStringArray, command: String) -> String:
	var species: String = TBw2PartyScript.species_of(ctx, TScriptCommands.arg(a, 0))
	if species.is_empty():
		ctx.fail("%s: there is no species '%s'" % [command, TScriptCommands.arg(a, 0)])
	return species


static func set_seen(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var species: String = _species(ctx, a, "setdexseen")
	if not species.is_empty():
		TBw2Pokedex.shared().set_species(species, false)
	return null


static func set_caught(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var species: String = _species(ctx, a, "setdexcaught")
	if not species.is_empty():
		TBw2Pokedex.shared().set_species(species, true)
	return null


static func check_seen(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var species: String = _species(ctx, a, "checkdexseen")
	TScript.set_var(TScript.RESULT, 1 if not species.is_empty() and TBw2Pokedex.shared().is_seen(species) else 0)
	return null


static func check_caught(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var species: String = _species(ctx, a, "checkdexcaught")
	TScript.set_var(TScript.RESULT, 1 if not species.is_empty() and TBw2Pokedex.shared().is_caught(species) else 0)
	return null


static func get_seen(_ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	TScript.set_var(TScript.RESULT, TBw2Pokedex.shared().seen_count())
	return null


static func get_caught(_ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	TScript.set_var(TScript.RESULT, TBw2Pokedex.shared().caught_count())
	return null
