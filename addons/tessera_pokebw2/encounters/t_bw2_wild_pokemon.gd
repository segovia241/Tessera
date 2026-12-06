class_name TBw2WildPokemon
extends RefCounted
## Which wild Pokémon appear and what they are like, after pokebw2's `src/ov036/enc_pokeset.c`:
## the encounter's setup from the lead Pokémon (`CreateEncountManager`,
## `SetupEncountFlagsByPartyPokeAbil`), the encounter rate it changes (`FieldEncount_CalcEncountRate`),
## the slot by its odds and the level in its range (`FieldEncount_GenWildPokeParam`), Repel and the
## abilities that keep weak Pokémon away (`FieldEncount_CheckLevelRepelled`), and the Pokémon itself
## (`FieldEncount_CreateWildPkm`: PID with its gender, ability bit and shiny check, the Shiny Charm's
## rolls, nature, Synchronize, held item). Every roll comes from a [TBw2EncounterRandom] in pokebw2's
## order; the IVs, which B2W2 takes from its other generator (Mersenne Twister), from its `mt`.
@warning_ignore_start("integer_division")

const MODE_NORMAL: int = 0
const MODE_EFFECT: int = 1
const MODE_SWEET_SCENT: int = 2
const MODE_FISHING: int = 3
const SEX_ANY: int = 0
const SEX_MALE: int = 1
const SEX_FEMALE: int = 2
const SHINY_RANDOM: int = 0
const SHINY_NEVER: int = 1
const SHINY_FORCED: int = 2
const RATIO_MALE_ONLY: int = 0
const RATIO_FEMALE_ONLY: int = 254
const RATIO_GENDERLESS: int = 255
const NO_SLOT: int = -1
const LOW_16: int = 0xFFFF
const LOW_32: int = 0xFFFFFFFF
const SHINY_CHARM: StringName = &"shinycharm"
const SHINY_CHARM_ROLLS: int = 2
## The chance of each of the species' held items (common, rare, very rare), in percent: in normal
## encounters without and with Compound Eyes, then in dark grass (`HELD_ITEM_RATES`).
const HELD_ITEM_RATES: Array[Array] = [[50, 5, 0], [60, 20, 0], [50, 5, 1], [60, 20, 5]]
const RATE_UP_ABILITIES: PackedStringArray = ["illuminate", "arenatrap", "noguard"]
const RATE_DOWN_ABILITIES: PackedStringArray = ["stench", "whitesmoke", "quickfeet"]
const CLEANSING_ITEMS: PackedStringArray = ["cleansetag", "pureincense"]
const DARK_GRASS_DOUBLE_CHANCE: int = 40
const CUTE_CHARM_CHANCE: int = 67
const HALF_CHANCE: int = 50
const HELD_ITEM_FILE: String = "held_items.json"

## The trainer ID the PIDs are checked against for shininess (B2W2's 32-bit ID: secret ID in the
## high half). Tessera has no trainer ID yet; a game sets it.
static var trainer_id: int = 0
## Wild held items per Showdown species id: [common, rare, very rare] Showdown item ids ("" none).
## Loaded from `held_items.json` beside the encounter tables (the pokebw2 importer writes it) the
## first time it is needed; a game may fill it itself.
static var held_items: Dictionary[String, PackedStringArray] = {}
static var _held_items_loaded: bool = false


## B2W2's `EncountManager`: what the lead Pokémon, Repel and the companion do to one encounter.
class Setup:
	extends RefCounted
	var kind: StringName = TBw2EncounterTable.GRASS
	var mode: int = MODE_NORMAL
	var forced: bool = false
	var is_fishing: bool = false
	var trainer_id: int = 0
	var lead_is_egg: bool = true
	var lead_species: String = ""
	var lead_item: String = ""
	var lead_ability: String = ""
	var lead_gender: String = "N"
	var lead_nature: String = ""
	var lead_level: int = 0
	var rate_up: bool = false
	var rate_down: bool = false
	var fishing_rate_up: bool = false
	var compound_eyes: bool = false
	var cute_charm: bool = false
	var magnet_pull: bool = false
	var static_ability: bool = false
	var higher_level: bool = false
	var repels_weaker: bool = false
	var synchronize: bool = false
	var repel_active: bool = false
	var pair_active: bool = false
	var double_battle: bool = false
	var poke_count: int = 1
	var odds_index: int = TBw2EncounterTable.ODDS_GRASS
	var slot_count: int = TBw2EncounterTable.SLOTS_12
	var lucky: int = 0


## One wild Pokémon chosen before it is made (`WildPkmParam`).
class Param:
	extends RefCounted
	var species: String = ""
	var level: int = 1
	var form: int = 0
	var slot: int = 0
	var sex: int = SEX_ANY
	var shiny_lock: int = SHINY_RANDOM
	var item: String = ""


## `CreateEncountManager`. `weather` is a [enum TMapProperties.Weather].
static func make_setup(party: TParty, kind: StringName, mode: int, weather: int, repel_active: bool, pair_active: bool, rng: TBw2EncounterRandom) -> Setup:
	var setup: Setup = Setup.new()
	setup.kind = kind
	setup.mode = mode
	setup.trainer_id = trainer_id & LOW_32
	if kind == TBw2EncounterTable.FISHING or kind == TBw2EncounterTable.RIPPLING_FISHING:
		setup.is_fishing = true
	var lead: TPokemon = party.at(0) if party != null and party.size() > 0 else null
	setup.lead_is_egg = lead == null or lead.egg
	if not setup.lead_is_egg:
		setup.lead_species = lead.species
		setup.lead_item = lead.item
		setup.lead_ability = BattleUtils.to_id(lead.ability)
		setup.lead_gender = lead.gender
		setup.lead_nature = lead.nature
		_ability_flags(setup, weather, rng)
	setup.repel_active = repel_active
	if setup.mode == MODE_SWEET_SCENT:
		setup.forced = true
		setup.mode = MODE_NORMAL
	if setup.mode == MODE_EFFECT:
		setup.forced = true
	setup.pair_active = pair_active
	setup.double_battle = false
	if kind == TBw2EncounterTable.DARK_GRASS and party != null and party.able_count() >= 2 and rng.lc(100) < DARK_GRASS_DOUBLE_CHANCE:
		setup.double_battle = true
	if setup.pair_active:
		setup.double_battle = true
	if setup.repels_weaker or setup.repel_active:
		var first: int = party.first_able() if party != null else -1
		setup.lead_level = party.at(first).level if first >= 0 else 0
	setup.poke_count = 2 if setup.double_battle else 1
	return setup


static func _ability_flags(setup: Setup, weather: int, rng: TBw2EncounterRandom) -> void:
	var ability: String = setup.lead_ability
	if ability in RATE_UP_ABILITIES:
		setup.rate_up = true
		return
	if ability in RATE_DOWN_ABILITIES:
		setup.rate_down = true
		return
	match ability:
		"sandveil":
			if weather == TMapProperties.Weather.SANDSTORM:
				setup.rate_down = true
			return
		"snowcloak":
			if weather == TMapProperties.Weather.SNOW or weather == TMapProperties.Weather.BLIZZARD:
				setup.rate_down = true
			return
		"stickyhold", "suctioncups":
			if setup.is_fishing:
				setup.fishing_rate_up = true
			return
		"compoundeyes":
			setup.compound_eyes = true
			return
	if ability == "cutecharm" and rng.lc(100) < CUTE_CHARM_CHANCE:
		setup.cute_charm = true
		return
	if rng.lc(100) < HALF_CHANCE:
		return
	match ability:
		"magnetpull":
			setup.magnet_pull = true
		"static":
			setup.static_ability = true
		"pressure", "hustle", "vitalspirit":
			setup.higher_level = true
		"intimidate", "keeneye":
			setup.repels_weaker = true
		"synchronize":
			setup.synchronize = true


## `FieldEncount_CalcEncountRate`: the chance in percent the lead Pokémon and its item leave.
static func encounter_rate(setup: Setup, base_rate: int) -> int:
	var value: int = base_rate
	if setup.is_fishing:
		if setup.fishing_rate_up:
			value *= 2
		return mini(value, 100)
	if setup.rate_up:
		value *= 2
	elif setup.rate_down:
		value /= 2
	if setup.lead_item in CLEANSING_ITEMS:
		value = base_rate * 2 / 3
	return mini(value, 100)


## `FieldEncount_CheckLevelRepelled`.
static func is_repelled(setup: Setup, level: int) -> bool:
	if setup.forced:
		return false
	if setup.repels_weaker and setup.lead_level >= level + 5:
		return true
	if not setup.is_fishing and setup.repel_active and level < setup.lead_level:
		return true
	return false


## `FieldEncount_GenWilds`: up to `setup.poke_count` wild Pokémon from `table`, without the ones
## repelled. A slot with no species gives nobody.
static func choose(table: TBw2EncounterTable, setup: Setup, rng: TBw2EncounterRandom) -> Array[Param]:
	var params: Array[Param] = []
	if table == null:
		return params
	var kind: StringName = setup.kind if setup.kind in TBw2EncounterTable.KINDS else TBw2EncounterTable.GRASS
	setup.kind = kind
	setup.odds_index = TBw2EncounterTable.odds_index(kind)
	setup.slot_count = TBw2EncounterTable.slot_count(kind)
	var slots: Array[TBw2EncounterSlot] = table.full_slots(kind)
	for i: int in setup.poke_count:
		var param: Param = _param(setup, slots, rng)
		if param.species.is_empty() or is_repelled(setup, param.level):
			continue
		params.append(param)
	return params


static func _param(setup: Setup, slots: Array[TBw2EncounterSlot], rng: TBw2EncounterRandom) -> Param:
	var index: int = NO_SLOT
	if setup.magnet_pull:
		index = _slot_of_type(setup, slots, "Steel", rng)
	elif setup.static_ability:
		index = _slot_of_type(setup, slots, "Electric", rng)
	if index == NO_SLOT:
		index = slot_by_odds(TBw2EncounterTable.odds(setup.kind, setup.lucky), setup.slot_count, rng)
	var param: Param = _from_slot(slots[index], rng)
	param.slot = index
	_higher_level(setup, slots, param)
	return param


## `GetEncountSlotByProbability`.
static func slot_by_odds(odds: PackedInt32Array, count: int, rng: TBw2EncounterRandom) -> int:
	var total: int = 0
	var roll: int = rng.lc_alt(100)
	for i: int in count:
		total += odds[i] if i < odds.size() else 0
		if roll < total:
			return i
	return count - 1


static func _from_slot(slot: TBw2EncounterSlot, rng: TBw2EncounterRandom) -> Param:
	var param: Param = Param.new()
	var spread: int = maxi(slot.max_level - slot.min_level, 0)
	param.level = slot.min_level + rng.lc(100) % (spread + 1)
	param.species = slot.species
	var forms: PackedStringArray = form_names(slot.species)
	if slot.form == TBw2EncounterSlot.FORM_RANDOM:
		var wild: PackedStringArray = wild_forms(slot.species)
		var picked: int = rng.lc_alt(wild.size())
		param.species = wild[picked] if picked < wild.size() else slot.species
		param.form = maxi(forms.find(param.species), 0)
	elif slot.form >= forms.size():
		param.form = 0
	else:
		param.form = slot.form
	return param


static func _slot_of_type(setup: Setup, slots: Array[TBw2EncounterSlot], type_name: String, rng: TBw2EncounterRandom) -> int:
	var candidates: PackedInt32Array = PackedInt32Array()
	for i: int in setup.slot_count:
		var slot: TBw2EncounterSlot = slots[i]
		if slot.form == TBw2EncounterSlot.FORM_RANDOM or slot.is_empty():
			continue
		var entry: BattleSpecies = BattleDex.get_species(slot.species)
		if entry != null and entry.resolved().has_type(type_name):
			candidates.append(i)
	if candidates.is_empty():
		return NO_SLOT
	return candidates[rng.lc(candidates.size())]


static func _higher_level(setup: Setup, slots: Array[TBw2EncounterSlot], param: Param) -> void:
	if not setup.higher_level:
		return
	var level: int = param.level
	var highest: int = level
	var has_range: bool = false
	for i: int in setup.slot_count:
		var slot: TBw2EncounterSlot = slots[i]
		if not has_range and slot.min_level != slot.max_level:
			has_range = true
		if param.species == slot.species and highest < slot.max_level:
			highest = slot.max_level
	if level + 5 <= highest and has_range:
		param.level += 5
	else:
		param.level = highest


## The species and its other forms (base first), as Showdown names them.
## The forms of a species that can be met in the wild, in the Dex's order (`formeOrder`, else the
## species and its other forms, then its cosmetic forms): every form but those only in battle (Mega,
## Primal, Gigantamax, `battleOnly`) and the Totems. What a slot's random form picks from.
static func wild_forms(species_name: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var entry: BattleSpecies = BattleDex.get_species(species_name)
	if entry == null:
		out.append(species_name)
		return out
	var base: BattleSpecies = BattleDex.get_species(entry.base_species) if not entry.base_species.is_empty() else entry
	if base == null:
		base = entry
	var names: Array = base.extra.get("formeOrder", []) as Array if base.extra.get("formeOrder") is Array else []
	if names.is_empty():
		names = [base.name] + Array(base.other_formes) + (base.extra.get("cosmeticFormes", []) as Array if base.extra.get("cosmeticFormes") is Array else [])
	for name: Variant in names:
		var form: BattleSpecies = BattleDex.get_species(str(name))
		if form != null and can_be_wild(form.forme, form.extra.has("battleOnly")) and not out.has(form.name):
			out.append(form.name)
	if out.is_empty():
		out.append(base.name)
	return out


## Whether a form of `forme` can be met in the wild: not a Mega, Primal or Gigantamax form, not one only
## in battle, not a Totem. The editor's encounter tables offer the same forms (`TEncountersPanel`).
static func can_be_wild(forme: String, battle_only: bool) -> bool:
	return not battle_only and not forme.begins_with("Mega") and not forme.begins_with("Primal") and forme != "Gmax" \
		and not forme.contains("Totem")


static func form_names(species_name: String) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	var entry: BattleSpecies = BattleDex.get_species(species_name)
	if entry == null:
		names.append(species_name)
		return names
	var base: BattleSpecies = BattleDex.get_species(entry.base_species) if not entry.base_species.is_empty() else entry
	if base == null:
		base = entry
	names.append(base.name)
	for other: String in base.other_formes:
		names.append(other)
	return names


## B2W2's gender ratio byte of a species (0 male only, 254 female only, 255 genderless, else the
## PID's low byte below it makes a female), from Showdown's gender data.
static func gender_ratio(species_name: String) -> int:
	var entry: BattleSpecies = BattleDex.get_species(species_name)
	if entry == null:
		return RATIO_GENDERLESS
	match entry.gender:
		"M":
			return RATIO_MALE_ONLY
		"F":
			return RATIO_FEMALE_ONLY
		"N":
			return RATIO_GENDERLESS
	var female: float = float(entry.gender_ratio.get("F", 0.5))
	if female <= 0.0:
		return RATIO_MALE_ONLY
	if female >= 1.0:
		return RATIO_FEMALE_ONLY
	if female <= 0.125:
		return 31
	if female <= 0.25:
		return 63
	if female <= 0.5:
		return 127
	if female <= 0.75:
		return 191
	return 225


static func is_fixed_gender(ratio: int) -> bool:
	return ratio == RATIO_MALE_ONLY or ratio == RATIO_FEMALE_ONLY or ratio == RATIO_GENDERLESS


## `PML_UtilDerivePkmSex`: "M", "F" or "N".
static func gender_of(ratio: int, pid: int) -> String:
	match ratio:
		RATIO_MALE_ONLY:
			return "M"
		RATIO_FEMALE_ONLY:
			return "F"
		RATIO_GENDERLESS:
			return "N"
	return "F" if (pid & 0xFF) < ratio else "M"


## `PML_UtilPIDIsRare`.
static func is_shiny(id: int, pid: int) -> bool:
	return (((id >> 16) & LOW_16) ^ (id & LOW_16) ^ ((pid >> 16) & LOW_16) ^ (pid & LOW_16)) < 8


static func _gender_value(ratio: int, sex: int) -> int:
	var value: int = 8
	if not is_fixed_gender(ratio):
		if sex == SEX_MALE:
			value = ratio
		else:
			value = ratio - 1
			if ratio == 0:
				value = 0
	return value


## `PML_GenPID` with the ability argument 2 that wild Pokémon use, so the ability bit is always
## flipped, as in B2W2.
static func make_pid(id: int, ratio: int, sex: int, shiny_lock: int, rng: TBw2EncounterRandom) -> int:
	var pid: int = 0
	if sex == SEX_ANY:
		pid = rng.lc(0)
	else:
		var high: int = rng.lc(0) & 0xFFFFFF00
		var value: int = _gender_value(ratio, sex)
		if sex == SEX_MALE and not is_fixed_gender(value):
			value += rng.lc(254 - value)
		elif sex == SEX_FEMALE and not is_fixed_gender(value):
			value = rng.lc(value) + 1
		pid = (value | high) & LOW_32
	var ability_bit: int = 2 << 16
	match shiny_lock:
		SHINY_FORCED:
			pid = (pid & 0xFF) | (((((id >> 16) & LOW_16) ^ (id & LOW_16) ^ (pid & 0xFF)) << 16) & LOW_32)
			if (pid & 0x10000) != ability_bit:
				pid ^= 0x10000
		SHINY_NEVER:
			if is_shiny(id, pid):
				pid ^= 0x10000000
			if (pid & 0x10000) != ability_bit:
				pid ^= 0x10000
		_:
			if (pid & 0x10000) != ability_bit:
				pid ^= 0x10000
	return pid & LOW_32


## `FieldEncount_GenPID`.
static func wild_pid(setup: Setup, ratio: int, param: Param, rng: TBw2EncounterRandom) -> int:
	var sex: int = SEX_ANY
	if not is_fixed_gender(ratio):
		if setup.cute_charm:
			if setup.lead_gender == "M":
				sex = SEX_FEMALE
			elif setup.lead_gender == "F":
				sex = SEX_MALE
		if param.sex == SEX_MALE:
			sex = SEX_MALE
		elif param.sex == SEX_FEMALE:
			sex = SEX_FEMALE
	var pid: int = make_pid(setup.trainer_id, ratio, sex, param.shiny_lock, rng)
	if param.shiny_lock != SHINY_NEVER and param.shiny_lock != SHINY_FORCED:
		var id: int = setup.trainer_id
		if ((((id >> 16) & LOW_16) ^ (id & LOW_16)) ^ (pid & LOW_16)) & 1:
			return pid | 0x80000000
		return pid & 0x7FFFFFFF
	return pid


## `FieldEncount_CreateWildPkm`: the Pokémon of `param`. `shiny_charm`: the bag has the Shiny Charm
## (two more PID rolls). Null when the dex has no such species. Under the randomizer the slot's species
## is first replaced by the area's one (`TBw2Randomizer.wild_here`), and its ability randomized.
static func make(setup: Setup, param: Param, rng: TBw2EncounterRandom, shiny_charm: bool = false) -> TPokemon:
	var species_name: String = TBw2Randomizer.wild_here(param.species)
	var ratio: int = gender_ratio(species_name)
	var rolls: int = 1 + (SHINY_CHARM_ROLLS if shiny_charm else 0)
	var pid: int = 0
	for i: int in rolls:
		pid = wild_pid(setup, ratio, param, rng)
		if is_shiny(setup.trainer_id, pid):
			break
	var pokemon: TPokemon = TPokemon.create(species_name, param.level, rng.mt)
	if pokemon == null:
		return null
	pokemon.personality = pid
	pokemon.shiny = is_shiny(setup.trainer_id, pid)
	pokemon.gender = gender_of(ratio, pid)
	var abilities: Dictionary[String, BattleAbility] = pokemon.dex_species().resolved().abilities
	var first: BattleAbility = abilities.get("0")
	var second: BattleAbility = abilities.get("1")
	if first != null:
		pokemon.ability = String(first.get_id())
	if second != null and pid & 0x10000:
		pokemon.ability = String(second.get_id())
	pokemon.nature = TPokemon.NATURES[rng.lc(TPokemon.NATURES.size())]
	if not param.item.is_empty():
		pokemon.item = param.item
	else:
		pokemon.item = held_item(species_name, setup.compound_eyes, setup.kind == TBw2EncounterTable.DARK_GRASS, rng)
	pokemon.ot_name = TSave.state().player_name
	pokemon.ot_id = setup.trainer_id & LOW_16
	if setup.synchronize:
		pokemon.nature = setup.lead_nature
	TBw2Randomizer.apply_ability(pokemon)
	pokemon.hp = pokemon.max_hp()
	return pokemon


## `FieldEncount_SetRandomHeldItem`: "" when it holds nothing.
static func held_item(species_name: String, compound_eyes: bool, dark_grass: bool, rng: TBw2EncounterRandom) -> String:
	var items: PackedStringArray = items_of(species_name)
	if items[0] == items[1]:
		return items[0]
	var odds: Array = HELD_ITEM_RATES[(2 if dark_grass else 0) + (1 if compound_eyes else 0)]
	var roll: int = rng.lc(100)
	var total: int = 0
	for i: int in 3:
		total += int(odds[i])
		if roll < total:
			return items[i]
	return ""


## The three wild held items of a species ("" for none).
static func items_of(species_name: String) -> PackedStringArray:
	_load_held_items()
	var id: String = BattleUtils.to_id(species_name)
	var found: PackedStringArray = held_items.get(id, PackedStringArray())
	if found.is_empty():
		var entry: BattleSpecies = BattleDex.get_species(species_name)
		if entry != null and not entry.base_species.is_empty():
			found = held_items.get(BattleUtils.to_id(entry.base_species), PackedStringArray())
	var result: PackedStringArray = PackedStringArray(["", "", ""])
	for i: int in mini(found.size(), 3):
		result[i] = found[i]
	return result


static func _load_held_items() -> void:
	if _held_items_loaded:
		return
	_held_items_loaded = true
	for dir: String in TBw2Encounters.TABLE_DIRS:
		var path: String = dir.path_join(HELD_ITEM_FILE)
		if not FileAccess.file_exists(path):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary:
			for key: Variant in data:
				var list: PackedStringArray = PackedStringArray()
				if data[key] is Array:
					for item: Variant in data[key]:
						list.append(str(item))
				if not held_items.has(str(key)):
					held_items[str(key)] = list
		return
