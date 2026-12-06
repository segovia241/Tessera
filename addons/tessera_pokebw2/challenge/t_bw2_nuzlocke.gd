class_name TBw2Nuzlocke
extends RefCounted
## The Nuzlocke mode: chosen at New Game and kept in the save as game flags (`docs/dev/FLAGS.md`), its
## clauses as switches, so a game may turn any of them around and the debug menu shows them. Neither
## Black 2 / White 2 nor La Base de Sky have it; the rules are the community's (Bulbapedia, "Nuzlocke
## Challenge") as Pokémon Uranium offers them at New Game.
##
## | Flag | Default | Rule |
## |---|---|---|
## | `FLAG_NUZLOCKE` | off | The mode. Every clause below only applies while it is on. |
## | `FLAG_NUZLOCKE_FIRST_ENCOUNTER` | on | Only the first wild Pokémon met in each capture zone may be caught (`TBw2CaptureZones`: a property the map maker sets). |
## | `FLAG_NUZLOCKE_DUPES` | on | A first encounter of a species already owned does not count: the zone stays open. |
## | `FLAG_NUZLOCKE_DUPES_FAMILY` | on | The dupes clause compares evolution lines (owning Pidove makes Tranquill a dupe); off, only the species itself. |
## | `FLAG_NUZLOCKE_SHINY` | on | A shiny may always be caught and does not use the zone. |
## | `FLAG_NUZLOCKE_NICKNAMES` | on | Every Pokémon caught is named: the name entry opens without asking. |
## | `FLAG_NUZLOCKE_SET_STYLE` | on | The battle style is Set whatever the options say (`TBw2Options.battle_style`). |
## | `FLAG_NUZLOCKE_PERMADEATH` | on | A Pokémon that faints in battle is marked dead for good (`TPokemon.dead`, the mark the party shows); it can still be revived and used. |
## | `FLAG_NUZLOCKE_NO_REVIVE` | off | Strict: a dead Pokémon stays fainted; no item, Pokémon Center or blackout brings it back. |
## | `VAR_NUZLOCKE_DEAD` | `DEAD_KEEP` | Where a dead Pokémon goes after the battle: it stays where it is (`DEAD_KEEP`), to the PC (`DEAD_BOX`), or it is released (`DEAD_RELEASE`). |
## When the whole party falls, the game asks whether to keep the rules (`TBw2WildBattle`'s wipe): kept,
## the run goes on after the blackout; dropped, the mode is turned off. The randomizer stays as it is.
## The level cap's tie-in is the general `FLAG_LEVEL_CAPS` (`TBw2LevelCap`), chosen on the same screen.
## The areas used and the dead are in `TBw2ChallengeSection`; the battle side is `TBw2NuzlockeBattle`.

const MODE: StringName = &"FLAG_NUZLOCKE"
const FIRST_ENCOUNTER: StringName = &"FLAG_NUZLOCKE_FIRST_ENCOUNTER"
const DUPES: StringName = &"FLAG_NUZLOCKE_DUPES"
const SHINY: StringName = &"FLAG_NUZLOCKE_SHINY"
const NICKNAMES: StringName = &"FLAG_NUZLOCKE_NICKNAMES"
const SET_STYLE: StringName = &"FLAG_NUZLOCKE_SET_STYLE"
const PERMADEATH: StringName = &"FLAG_NUZLOCKE_PERMADEATH"
const DUPES_FAMILY: StringName = &"FLAG_NUZLOCKE_DUPES_FAMILY"
const NO_REVIVE: StringName = &"FLAG_NUZLOCKE_NO_REVIVE"
const DEAD: StringName = &"VAR_NUZLOCKE_DEAD"
const DEAD_KEEP: int = 0
const DEAD_BOX: int = 1
const DEAD_RELEASE: int = 2
const SECTION: String = "BW2_FLAGS_SECTION_NUZLOCKE"
const SECTION_ORDER: int = 50
## Why a Ball cannot be thrown (`TBw2WildBattle.ball_refusal`).
const REFUSE_AREA_USED: StringName = &"BW2_NUZLOCKE_BALL_AREA_USED"
const REFUSE_DUPE: StringName = &"BW2_NUZLOCKE_BALL_DUPE"
## The keys the battle's context gets from `judge`.
const CONTEXT_AREA: String = "nuzlocke_area"
const CONTEXT_REFUSAL: String = "nuzlocke_refusal"
const CONTEXT_COUNTS: String = "nuzlocke_counts"
## The clauses and their defaults, in the order the New Game screen shows them.
const CLAUSES: Dictionary[StringName, bool] = {
	&"FLAG_NUZLOCKE_FIRST_ENCOUNTER": true, &"FLAG_NUZLOCKE_DUPES": true, &"FLAG_NUZLOCKE_DUPES_FAMILY": true,
	&"FLAG_NUZLOCKE_SHINY": true, &"FLAG_NUZLOCKE_NICKNAMES": true, &"FLAG_NUZLOCKE_SET_STYLE": true,
	&"FLAG_NUZLOCKE_PERMADEATH": true, &"FLAG_NUZLOCKE_NO_REVIVE": false,
}


static func define() -> void:
	TGameFlags.define_section(SECTION, SECTION_ORDER)
	var mode: TGameFlags.Definition = TGameFlags.define_switch(MODE, false, "BW2_FLAG_NUZLOCKE", SECTION, TBw2Flags.OWNER)
	mode.description_key = "BW2_FLAG_NUZLOCKE_INFO"
	for clause_name: StringName in CLAUSES:
		var label: String = "BW2_" + String(clause_name).trim_prefix("FLAG_")
		var item: TGameFlags.Definition = TGameFlags.define_switch(clause_name, CLAUSES[clause_name], label, SECTION, TBw2Flags.OWNER)
		item.description_key = label + "_INFO"
	var dead: TGameFlags.Definition = TGameFlags.define_choice(DEAD, DEAD_KEEP,
		{DEAD_KEEP: "BW2_NUZLOCKE_DEAD_KEEP", DEAD_BOX: "BW2_NUZLOCKE_DEAD_BOX", DEAD_RELEASE: "BW2_NUZLOCKE_DEAD_RELEASE"} as Dictionary[int, String],
		"BW2_NUZLOCKE_DEAD", SECTION, TBw2Flags.OWNER)
	dead.description_key = "BW2_NUZLOCKE_DEAD_INFO"
	TPokemon.stays_fainted = stays_fainted


static func is_on() -> bool:
	return TGameFlags.flag(MODE)


## Whether the clause `clause_name` (a `FLAG_NUZLOCKE_*`) applies now: the mode on and the clause on.
static func clause(clause_name: StringName) -> bool:
	return is_on() and TGameFlags.flag(clause_name)


## Starts a run with every clause at its default (call it after `TSave.new_game`).
static func start() -> void:
	TGameFlags.set_value(MODE, true)
	for clause_name: StringName in CLAUSES:
		TGameFlags.reset(clause_name, TGameFlags.Kind.SWITCH)
	TBw2ChallengeSection.shared().reset()


## Whether a fainted `pokemon` may be brought back (a Revive, a Rare Candy, the Pokémon Center): yes,
## unless it is dead and the strict switch is on.
static func can_revive(pokemon: TPokemon) -> bool:
	return pokemon != null and not stays_fainted(pokemon)


## `TPokemon.stays_fainted`: a dead Pokémon under `FLAG_NUZLOCKE_NO_REVIVE`.
static func stays_fainted(pokemon: TPokemon) -> bool:
	return pokemon != null and pokemon.dead and clause(PERMADEATH) and clause(NO_REVIVE)


## The capture zone the player is in on `map` (`TBw2CaptureZones.zone_here`); "" without a map.
static func area_of(map: TesseraMap) -> String:
	return TBw2CaptureZones.zone_here(map)


## The first species of `species_name`'s evolution family (its base form's earliest pre-evolution), as
## a Showdown id: what the dupes clause compares.
static func family_of(species_name: String) -> String:
	var entry: BattleSpecies = BattleDex.get_species(species_name)
	if entry == null:
		return BattleUtils.to_id(species_name)
	var guard: int = 0
	while not entry.prevo.is_empty() and guard < 4:
		var parent: BattleSpecies = BattleDex.get_species(entry.prevo)
		if parent == null:
			break
		entry = parent
		guard += 1
	return BattleUtils.to_id(entry.base_species if not entry.base_species.is_empty() else entry.name)


## Whether `species_name` is already owned (the Pokédex's caught species): any of its evolution line
## with `FLAG_NUZLOCKE_DUPES_FAMILY`, else the species itself.
static func is_dupe(species_name: String) -> bool:
	if not TGameFlags.flag(DUPES_FAMILY):
		return TBw2Pokedex.shared().is_caught(species_name)
	var family: String = family_of(species_name)
	for owned: Variant in TBw2Pokedex.shared().caught_species():
		if family_of(str(owned)) == family:
			return true
	return false


## What the first-encounter rule says of a wild battle against `wild` in `area`, as the context keys
## `CONTEXT_REFUSAL` (why a Ball cannot be thrown, "" when it can) and `CONTEXT_COUNTS` (the battle is
## the area's first encounter: its end writes the result). A counted encounter is written at once as
## `RESULT_PENDING`, so leaving the battle any way leaves the area used.
static func judge(wild: Array[TPokemon], area: String) -> Dictionary:
	var verdict: Dictionary = {CONTEXT_AREA: area, CONTEXT_REFUSAL: "", CONTEXT_COUNTS: false}
	if not clause(FIRST_ENCOUNTER) or wild.is_empty() or area.is_empty():
		return verdict
	var first: TPokemon = wild[0]
	var shiny: bool = false
	for pokemon: TPokemon in wild:
		shiny = shiny or pokemon.shiny
	var section: TBw2ChallengeSection = TBw2ChallengeSection.shared()
	if shiny and clause(SHINY):
		return verdict
	if section.is_used(area):
		verdict[CONTEXT_REFUSAL] = String(REFUSE_AREA_USED)
		return verdict
	if clause(DUPES) and is_dupe(first.species):
		verdict[CONTEXT_REFUSAL] = String(REFUSE_DUPE)
		return verdict
	verdict[CONTEXT_COUNTS] = true
	section.record(area, first.species, TBw2ChallengeSection.RESULT_PENDING, first.shiny)
	return verdict


## Marks `pokemon` dead (permadeath) and writes it in the graveyard. False when the rule is off or it
## already was (the mark is for good: a revived dead Pokémon that faints again is not buried twice).
static func mark_dead(pokemon: TPokemon, area: String = "", foe: String = "") -> bool:
	if pokemon == null or pokemon.dead or not clause(PERMADEATH):
		return false
	pokemon.dead = true
	pokemon.hp = 0
	pokemon.status = ""
	TBw2ChallengeSection.shared().bury(pokemon, area, foe)
	return true


## Whether the whole party has fallen under the Nuzlocke (and someone is in it): the game asks whether
## to keep the rules.
static func is_wiped_out(party: TParty) -> bool:
	if not is_on() or party == null or party.is_empty():
		return false
	for pokemon: TPokemon in party.members:
		if not pokemon.egg and not pokemon.is_fainted():
			return false
	return true


## After a battle, the dead of the party go where `VAR_NUZLOCKE_DEAD` says. Returns how many moved.
static func put_away_dead(party: TParty) -> int:
	var where: int = TGameFlags.number(DEAD)
	if not clause(PERMADEATH) or where == DEAD_KEEP or party == null:
		return 0
	var moved: int = 0
	for index: int in range(party.size() - 1, -1, -1):
		var pokemon: TPokemon = party.at(index)
		if pokemon == null or not pokemon.dead or party.size() <= 1:
			continue
		if where == DEAD_BOX:
			if TPokemonBoxes.shared().is_full():
				continue
			party.remove(index)
			TPokemonBoxes.shared().deposit(pokemon)
		else:
			party.remove(index)
		moved += 1
	return moved


## After the whole party fell: the rules stay (`keep`) or the mode is turned off and the run marked
## failed. The randomizer is not touched. A strict run that keeps its rules gets its dead back on their
## feet this once, or the party could never fight again.
static func after_wipe(keep: bool) -> void:
	var section: TBw2ChallengeSection = TBw2ChallengeSection.shared()
	section.wipes += 1
	if not keep:
		section.failed = true
		TGameFlags.set_value(MODE, false)
		return
	for pokemon: TPokemon in TParty.current().members:
		if pokemon.is_kept_fainted():
			pokemon.hp = pokemon.max_hp()
