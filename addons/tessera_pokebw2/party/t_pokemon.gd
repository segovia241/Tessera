class_name TPokemon
extends RefCounted
## One Pokémon the player owns, with what it keeps between battles: HP, status, PP, held item,
## experience, origin. Stats come from the battle dex (`BattleDex`) with the standard formulas, so a
## Pokémon has the same HP here and in battle. `to_dict` / `from_dict` are the save shape,
## `to_packed` / `from_packed` the Showdown packed team entry battles start from.
@warning_ignore_start("integer_division")

const MAX_LEVEL: int = 100
const MAX_MOVES: int = 4
const MAX_IV: int = 31
const MAX_EV: int = 252
const MAX_EV_TOTAL: int = 510
const MAX_PP_UPS: int = 3
const DEFAULT_FRIENDSHIP: int = 70
const STATS: PackedStringArray = ["hp", "atk", "def", "spa", "spd", "spe"]
const NATURES: PackedStringArray = ["Hardy", "Lonely", "Brave", "Adamant", "Naughty", "Bold", "Docile", "Relaxed",
	"Impish", "Lax", "Timid", "Hasty", "Serious", "Jolly", "Naive", "Modest", "Mild", "Quiet", "Bashful", "Rash",
	"Calm", "Gentle", "Sassy", "Careful", "Quirky"]
const STATUSES: PackedStringArray = ["brn", "par", "slp", "frz", "psn", "tox"]
const MARKINGS: PackedStringArray = ["circle", "triangle", "square", "heart", "star", "diamond"]
const CHARACTERISTIC_ORDER: PackedStringArray = ["hp", "atk", "def", "spe", "spa", "spd"]

## Showdown species name, form included ("Pikachu", "Rotom-Wash").
var species: String = ""
var nickname: String = ""
var level: int = 5
var experience: int = 0
var nature: String = "Hardy"
## Showdown ability id.
var ability: String = ""
## Showdown item id, "" for none.
var item: String = ""
## Showdown move ids, up to four.
var moves: PackedStringArray = PackedStringArray()
var move_pp: PackedInt32Array = PackedInt32Array()
var pp_ups: PackedInt32Array = PackedInt32Array()
var ivs: Dictionary[String, int] = {"hp": 31, "atk": 31, "def": 31, "spa": 31, "spd": 31, "spe": 31}
var evs: Dictionary[String, int] = {"hp": 0, "atk": 0, "def": 0, "spa": 0, "spd": 0, "spe": 0}
## "M", "F" or "N".
var gender: String = "N"
var shiny: bool = false
var hp: int = 0
## "", "brn", "par", "slp", "frz", "psn" or "tox".
var status: String = ""
var friendship: int = DEFAULT_FRIENDSHIP
var egg: bool = false
var ot_name: String = ""
var ot_id: int = 0
var ot_gender: String = "M"
var met_location: String = ""
var met_level: int = 0
## "YYYY-MM-DD".
var met_date: String = ""
var egg_location: String = ""
var egg_date: String = ""
## Showdown item id of the ball.
var ball: String = "pokeball"
## Bit 0 circle, 1 triangle, 2 square, 3 heart, 4 star, 5 diamond.
var markings: int = 0
## The Pokémon fused into this one (`TBw2Fusion`: Zekrom into Kyurem-Black), in the save's shape, with
## `fused_from` (the species this one was before); empty when it is not fused.
var fused: Dictionary = {}
## Strain in the high nibble, days left in the low one, as B2W2 stores it.
var pokerus: int = 0
var personality: int = 0
var tera_type: String = ""
var dynamax_level: int = 0
var gigantamax: bool = false
## Marked dead by a challenge rule (`TBw2Nuzlocke`, fainted = dead). The mark stays for good; the
## Pokémon can still be revived and used unless `stays_fainted` says no.
var dead: bool = false
## Whether a Pokémon must stay fainted: a dead one under the Nuzlocke's no-revive switch
## (`TBw2Nuzlocke.stays_fainted`, set by its boot). Empty: nothing stays fainted.
static var stays_fainted: Callable = Callable()


## A new Pokémon as a wild one would be: its last four level-up moves, random nature, ability,
## gender and IVs. Null when the dex has no such species.
static func create(p_species_name: String, at_level: int = 5, rng: RandomNumberGenerator = null) -> TPokemon:
	var entry: BattleSpecies = BattleDex.get_species(p_species_name)
	if entry == null:
		return null
	var random: RandomNumberGenerator = rng
	if random == null:
		random = RandomNumberGenerator.new()
		random.randomize()
	var pokemon: TPokemon = TPokemon.new()
	pokemon.species = entry.name
	pokemon.level = clampi(at_level, 1, MAX_LEVEL)
	pokemon.experience = pokemon.experience_at(pokemon.level)
	pokemon.nature = NATURES[random.randi() % NATURES.size()]
	var slots: PackedStringArray = PackedStringArray()
	var abilities: Dictionary[String, BattleAbility] = entry.resolved().abilities
	for slot: String in ["0", "1"]:
		if abilities.get(slot) != null:
			slots.append(slot)
	if not slots.is_empty():
		pokemon.ability = String(abilities[slots[random.randi() % slots.size()]].get_id())
	if not entry.gender.is_empty():
		pokemon.gender = entry.gender
	else:
		pokemon.gender = "M" if random.randf() < float(entry.gender_ratio.get("M", 0.5)) else "F"
	pokemon.shiny = random.randi() % 4096 == 0
	for stat_name: String in STATS:
		pokemon.ivs[stat_name] = random.randi() % (MAX_IV + 1)
	pokemon.personality = int(random.randi())
	pokemon.moves = level_up_moves(entry, pokemon.level)
	pokemon.restore_pp()
	pokemon.hp = pokemon.max_hp()
	pokemon.met_level = pokemon.level
	return pokemon


## The last four moves `entry` learns by level up to `at_level`, in the newest generation with data.
static func level_up_moves(entry: BattleSpecies, at_level: int) -> PackedStringArray:
	var learnset: Dictionary[StringName, PackedStringArray] = entry.get_learnset()
	var learned: Array[Array] = []
	for generation: int in range(9, 0, -1):
		learned.clear()
		var prefix: String = "%dL" % generation
		for move_id: StringName in learnset:
			for source: String in learnset[move_id]:
				if source.begins_with(prefix):
					var at: int = int(source.substr(prefix.length()))
					if at <= at_level:
						learned.append([at, String(move_id)])
					break
		if not learned.is_empty():
			break
	learned.sort_custom(func(a: Array, b: Array) -> bool:
		return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and String(a[1]) < String(b[1])))
	var result: PackedStringArray = PackedStringArray()
	for pair: Array in learned:
		var id: String = String(pair[1])
		var found: int = result.find(id)
		if found >= 0:
			result.remove_at(found)
		result.append(id)
	while result.size() > MAX_MOVES:
		result.remove_at(0)
	return result


## One stat with the standard formula.
static func compute_stat(p_stat: String, base: int, iv: int, ev: int, at_level: int, stat_nature: BattleNature = null) -> int:
	var inner: int = 2 * base + iv + ev / 4
	if p_stat == "hp":
		if base == 1:
			return 1
		return inner * at_level / 100 + at_level + 10
	var value: int = inner * at_level / 100 + 5
	if stat_nature != null:
		if stat_nature.plus == p_stat and stat_nature.minus != p_stat:
			value = value * 110 / 100
		elif stat_nature.minus == p_stat and stat_nature.plus != p_stat:
			value = value * 90 / 100
	return value


func dex_species() -> BattleSpecies:
	return BattleDex.get_species(species)


func species_id() -> String:
	return BattleUtils.to_id(species)


func species_name() -> String:
	var entry: BattleSpecies = dex_species()
	return entry.name if entry != null else species


## The species without its form ("Rotom" for "Rotom-Wash").
func base_species() -> String:
	var entry: BattleSpecies = dex_species()
	if entry == null:
		return species
	return entry.base_species if not entry.base_species.is_empty() else entry.name


## The form name ("Wash"), "" for the base form.
func form() -> String:
	var entry: BattleSpecies = dex_species()
	return entry.forme if entry != null else ""


func dex_number() -> int:
	var entry: BattleSpecies = dex_species()
	return entry.num if entry != null else 0


## The name shown: its nickname, else its species without the form ("Raichu" for Raichu of Alola,
## as the games name a Pokémon with no nickname).
func display_name() -> String:
	return nickname if not nickname.is_empty() else base_species()


func types() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var entry: BattleSpecies = dex_species()
	if entry != null:
		for name: String in entry.resolved().get_type_names():
			result.append(name)
	return result


func base_stats() -> Dictionary[String, int]:
	var entry: BattleSpecies = dex_species()
	if entry == null:
		return {"hp": 1, "atk": 1, "def": 1, "spa": 1, "spd": 1, "spe": 1}
	return entry.resolved().base_stats


func dex_nature() -> BattleNature:
	return BattleDex.get_nature(nature)


func stat(id: String) -> int:
	return compute_stat(id, int(base_stats().get(id, 1)), int(ivs.get(id, MAX_IV)), int(evs.get(id, 0)), level, dex_nature())


func stats() -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var base: Dictionary[String, int] = base_stats()
	var stat_nature: BattleNature = dex_nature()
	for id: String in STATS:
		result[id] = compute_stat(id, int(base.get(id, 1)), int(ivs.get(id, MAX_IV)), int(evs.get(id, 0)), level, stat_nature)
	return result


func max_hp() -> int:
	return stat("hp")


func is_fainted() -> bool:
	return hp <= 0


## Can fight: not an egg and with HP left.
func is_able() -> bool:
	return not egg and hp > 0


func ev_total() -> int:
	var total: int = 0
	for id: String in STATS:
		total += int(evs.get(id, 0))
	return total


func ability_name() -> String:
	var entry: BattleAbility = BattleDex.get_ability(ability)
	return entry.name if entry != null else ability


func item_name() -> String:
	var entry: BattleItem = BattleDex.get_item(item)
	return entry.name if entry != null else item


## The name of a known move as the player reads it, in the game's language (`TPokemonText.move_name`).
## Not for the battle's data: `to_packed` names moves as the Dex does.
func move_name(index: int) -> String:
	if index < 0 or index >= moves.size():
		return ""
	return TPokemonText.move_name(moves[index])


func move_max_pp(index: int) -> int:
	if index < 0 or index >= moves.size():
		return 0
	var entry: BattleMove = BattleDex.get_move(moves[index])
	if entry == null:
		return 0
	if entry.no_pp_boosts:
		return entry.pp
	var ups: int = pp_ups[index] if index < pp_ups.size() else 0
	return entry.pp + entry.pp * ups / 5


func restore_pp() -> void:
	_fit_moves()
	for i: int in moves.size():
		move_pp[i] = move_max_pp(i)


func heal() -> void:
	hp = 0 if is_kept_fainted() else max_hp()
	status = ""
	restore_pp()


## Whether nothing may bring this Pokémon back (`stays_fainted`).
func is_kept_fainted() -> bool:
	return dead and stays_fainted.is_valid() and bool(stays_fainted.call(self))


func knows_move(move_id: String) -> bool:
	return moves.has(BattleUtils.to_id(move_id))


## Learns a move; with four it replaces the one at `replace_index`. False when there is no room.
func learn_move(move_id: String, replace_index: int = -1) -> bool:
	var id: String = BattleUtils.to_id(move_id)
	_fit_moves()
	if moves.size() < MAX_MOVES:
		moves.append(id)
		pp_ups.append(0)
		move_pp.append(0)
		move_pp[moves.size() - 1] = move_max_pp(moves.size() - 1)
		return true
	if replace_index < 0 or replace_index >= moves.size():
		return false
	moves[replace_index] = id
	pp_ups[replace_index] = 0
	move_pp[replace_index] = move_max_pp(replace_index)
	return true


func swap_moves(a: int, b: int) -> bool:
	_fit_moves()
	if a == b or a < 0 or b < 0 or a >= moves.size() or b >= moves.size():
		return false
	var move: String = moves[a]
	moves[a] = moves[b]
	moves[b] = move
	var pp: int = move_pp[a]
	move_pp[a] = move_pp[b]
	move_pp[b] = pp
	var ups: int = pp_ups[a]
	pp_ups[a] = pp_ups[b]
	pp_ups[b] = ups
	return true


func growth_curve() -> String:
	return TPokemonGrowth.curve_of(species)


func experience_at(at_level: int) -> int:
	return TPokemonGrowth.experience_for(growth_curve(), at_level)


func experience_to_next() -> int:
	if level >= MAX_LEVEL:
		return 0
	return maxi(0, experience_at(level + 1) - experience)


## 0..1 of the way from this level to the next.
func experience_progress() -> float:
	if level >= MAX_LEVEL:
		return 0.0
	var low: int = experience_at(level)
	var high: int = experience_at(level + 1)
	return clampf(float(experience - low) / maxf(1.0, float(high - low)), 0.0, 1.0)


## Sets the level, raising the experience to it and keeping the damage taken.
func set_level(new_level: int) -> void:
	var old_max: int = max_hp()
	level = clampi(new_level, 1, MAX_LEVEL)
	experience = maxi(experience, experience_at(level))
	if hp > 0:
		hp = clampi(hp + max_hp() - old_max, 1, max_hp())


## Adds experience and returns how many levels were gained.
func add_experience(amount: int) -> int:
	var before: int = level
	experience = mini(experience + maxi(0, amount), experience_at(MAX_LEVEL))
	var target: int = level
	while target < MAX_LEVEL and experience >= experience_at(target + 1):
		target += 1
	if target != level:
		set_level(target)
	return level - before


func has_marking(index: int) -> bool:
	return markings & (1 << index) != 0


func set_marking(index: int, on: bool) -> void:
	if on:
		markings |= 1 << index
	else:
		markings &= ~(1 << index)


func pokerus_strain() -> int:
	return (pokerus >> 4) & 0xf


func pokerus_days() -> int:
	return pokerus & 0xf


func has_pokerus() -> bool:
	return pokerus & 0xf != 0


func is_pokerus_cured() -> bool:
	return pokerus & 0xf == 0 and pokerus & 0xf0 != 0


## What a status icon shows: "fnt" without HP, else the status, else "pkrs" with Pokérus (unless
## `with_pokerus` is false: the party list shows no Pokérus), else "".
func status_key(with_pokerus: bool = true) -> String:
	if egg:
		return ""
	if hp <= 0:
		return "fnt"
	if STATUSES.has(status):
		return status
	return "pkrs" if with_pokerus and has_pokerus() else ""


## How full the HP is, from 0 to 1.
func hp_ratio() -> float:
	return clampf(float(hp) / float(maxi(1, max_hp())), 0.0, 1.0)


## The colour band of this Pokémon's HP bar (`hp_band_of`).
func hp_band() -> String:
	return hp_band_of(hp, max_hp())


## The colour band of an HP bar showing `left` of `top`, as B2W2's gauges colour it: "green" above
## half, "yellow" down to a fifth, "red" below, "" with nothing left.
static func hp_band_of(left: int, top: int) -> String:
	if left <= 0:
		return ""
	var ratio: float = float(left) / float(maxi(1, top))
	return "green" if ratio > 0.5 else ("yellow" if ratio > 0.2 else "red")


## The stat whose highest IV names the characteristic, and that IV modulo 5.
func characteristic() -> Array:
	var start: int = posmod(personality, 6)
	var best: String = ""
	var value: int = -1
	for k: int in 6:
		var id: String = CHARACTERISTIC_ORDER[(start + k) % 6]
		var iv: int = int(ivs.get(id, 0))
		if iv > value:
			value = iv
			best = id
	return [best, value % 5]


func duplicate_pokemon() -> TPokemon:
	return TPokemon.from_dict(to_dict())


func to_dict() -> Dictionary:
	_fit_moves()
	return {
		"species": species, "nickname": nickname, "level": level, "experience": experience, "nature": nature,
		"ability": ability, "item": item, "moves": Array(moves), "move_pp": Array(move_pp), "pp_ups": Array(pp_ups),
		"ivs": _stat_list(ivs, MAX_IV), "evs": _stat_list(evs, 0), "gender": gender, "shiny": shiny, "hp": hp,
		"status": status, "friendship": friendship, "egg": egg, "ot_name": ot_name, "ot_id": ot_id,
		"ot_gender": ot_gender, "met_location": met_location, "met_level": met_level, "met_date": met_date,
		"egg_location": egg_location, "egg_date": egg_date, "ball": ball, "markings": markings, "pokerus": pokerus,
		"personality": personality, "tera_type": tera_type, "dynamax_level": dynamax_level, "gigantamax": gigantamax,
		"fused": fused.duplicate(true), "dead": dead,
	}


## Reads the save shape; missing or wrongly typed keys keep their defaults. Null without a species.
static func from_dict(data: Dictionary) -> TPokemon:
	var name: String = _text(data.get("species"), "")
	if name.is_empty():
		return null
	var pokemon: TPokemon = TPokemon.new()
	pokemon.species = name
	pokemon.nickname = _text(data.get("nickname"), "")
	pokemon.level = clampi(_int(data.get("level"), 5), 1, MAX_LEVEL)
	pokemon.experience = maxi(_int(data.get("experience"), pokemon.experience_at(pokemon.level)), 0)
	pokemon.nature = _text(data.get("nature"), "Hardy")
	pokemon.ability = _text(data.get("ability"), "")
	pokemon.item = _text(data.get("item"), "")
	var move_list: Variant = data.get("moves")
	if move_list is Array or move_list is PackedStringArray:
		for entry: Variant in move_list:
			if pokemon.moves.size() < MAX_MOVES and (entry is String or entry is StringName) and not String(entry).is_empty():
				pokemon.moves.append(BattleUtils.to_id(String(entry)))
	pokemon.pp_ups = _int_list(data.get("pp_ups"), pokemon.moves.size(), 0)
	for i: int in pokemon.pp_ups.size():
		pokemon.pp_ups[i] = clampi(pokemon.pp_ups[i], 0, MAX_PP_UPS)
	pokemon.move_pp = _int_list(data.get("move_pp"), pokemon.moves.size(), -1)
	for i: int in pokemon.move_pp.size():
		var top: int = pokemon.move_max_pp(i)
		pokemon.move_pp[i] = top if pokemon.move_pp[i] < 0 else mini(pokemon.move_pp[i], top)
	_read_stats(data.get("ivs"), pokemon.ivs, MAX_IV)
	_read_stats(data.get("evs"), pokemon.evs, MAX_EV)
	var gender_text: String = _text(data.get("gender"), "N")
	pokemon.gender = gender_text if gender_text in ["M", "F", "N"] else "N"
	pokemon.shiny = _bool(data.get("shiny"), false)
	pokemon.egg = _bool(data.get("egg"), false)
	var top_hp: int = pokemon.max_hp()
	pokemon.hp = clampi(_int(data.get("hp"), top_hp), 0, top_hp)
	var status_text: String = _text(data.get("status"), "")
	pokemon.status = status_text if STATUSES.has(status_text) else ""
	pokemon.friendship = clampi(_int(data.get("friendship"), DEFAULT_FRIENDSHIP), 0, 255)
	pokemon.ot_name = _text(data.get("ot_name"), "")
	pokemon.ot_id = _int(data.get("ot_id"), 0)
	if data.get("fused") is Dictionary and not _text((data["fused"] as Dictionary).get("species"), "").is_empty():
		pokemon.fused = (data["fused"] as Dictionary).duplicate(true)
	pokemon.ot_gender = _text(data.get("ot_gender"), "M")
	pokemon.met_location = _text(data.get("met_location"), "")
	pokemon.met_level = _int(data.get("met_level"), 0)
	pokemon.met_date = _text(data.get("met_date"), "")
	pokemon.egg_location = _text(data.get("egg_location"), "")
	pokemon.egg_date = _text(data.get("egg_date"), "")
	pokemon.ball = _text(data.get("ball"), "pokeball")
	pokemon.markings = _int(data.get("markings"), 0) & 0x3f
	pokemon.pokerus = _int(data.get("pokerus"), 0) & 0xff
	pokemon.personality = _int(data.get("personality"), 0)
	pokemon.tera_type = _text(data.get("tera_type"), "")
	pokemon.dynamax_level = clampi(_int(data.get("dynamax_level"), 0), 0, 10)
	pokemon.gigantamax = _bool(data.get("gigantamax"), false)
	pokemon.dead = _bool(data.get("dead"), false)
	return pokemon


## The Showdown packed team entry of this Pokémon (`NICKNAME|SPECIES|ITEM|ABILITY|MOVES|NATURE|EVS|
## GENDER|IVS|SHINY|LEVEL|HAPPINESS,HPTYPE,POKEBALL,GIGANTAMAX,DYNAMAXLEVEL,TERATYPE`).
func to_packed() -> String:
	var name: String = species_name()
	var shown: String = _pack_text(nickname) if not nickname.is_empty() else name
	var parts: PackedStringArray = PackedStringArray()
	parts.append(shown)
	parts.append("" if BattleUtils.to_id(shown) == BattleUtils.to_id(name) else _pack_name(name))
	parts.append(_pack_name(item_name()))
	parts.append(_pack_name(ability_name()))
	var move_names: PackedStringArray = PackedStringArray()
	for i: int in moves.size():
		var entry: BattleMove = BattleDex.get_move(moves[i])
		move_names.append(_pack_name(entry.name if entry != null else moves[i]))
	parts.append(",".join(move_names))
	parts.append(nature)
	parts.append(_pack_stats(evs, 0))
	parts.append(gender if gender == "M" or gender == "F" else "")
	parts.append(_pack_stats(ivs, MAX_IV))
	parts.append("S" if shiny else "")
	parts.append("" if level == 100 else str(level))
	var tail: String = "" if friendship == 255 else str(friendship)
	var has_gmax: bool = gigantamax and dex_species() != null and not dex_species().can_gigantamax.is_empty()
	if not ball.is_empty() or has_gmax or dynamax_level != 10 or not tera_type.is_empty():
		var ball_entry: BattleItem = BattleDex.get_item(ball)
		tail += "," + "," + _pack_name(ball_entry.name if ball_entry != null else ball)
		tail += "," + ("G" if has_gmax else "")
		tail += "," + ("" if dynamax_level == 10 else str(dynamax_level))
		tail += "," + tera_type
	parts.append(tail)
	return "|".join(parts)


## Reads one packed team entry. What the packed format does not carry (experience, PP, HP, origin)
## gets its defaults: full HP and PP, the experience of its level. Null when the entry is not valid.
static func from_packed(entry: String) -> TPokemon:
	var parts: PackedStringArray = entry.strip_edges().trim_suffix("]").split("|")
	if parts.size() < 11:
		return null
	var species_text: String = parts[1] if not parts[1].is_empty() else parts[0]
	var dex_entry: BattleSpecies = BattleDex.get_species(species_text)
	if dex_entry == null:
		return null
	var pokemon: TPokemon = TPokemon.new()
	pokemon.species = dex_entry.name
	pokemon.nickname = "" if parts[1].is_empty() or parts[0] == dex_entry.name else parts[0]
	var item_entry: BattleItem = BattleDex.get_item(parts[2])
	pokemon.item = String(item_entry.get_id()) if item_entry != null else BattleUtils.to_id(parts[2])
	if parts[3] in ["", "0", "1", "H", "S"]:
		var slot: BattleAbility = dex_entry.resolved().abilities.get(parts[3] if not parts[3].is_empty() else "0")
		pokemon.ability = String(slot.get_id()) if slot != null else ""
	else:
		pokemon.ability = BattleUtils.to_id(parts[3])
	for move: String in parts[4].split(",", false):
		if pokemon.moves.size() < MAX_MOVES:
			pokemon.moves.append(BattleUtils.to_id(move))
	var nature_entry: BattleNature = BattleDex.get_nature(parts[5])
	pokemon.nature = nature_entry.name if nature_entry != null else "Hardy"
	_unpack_stats(parts[6], pokemon.evs, 0, MAX_EV)
	pokemon.gender = parts[7] if parts[7] == "M" or parts[7] == "F" else "N"
	_unpack_stats(parts[8], pokemon.ivs, MAX_IV, MAX_IV)
	pokemon.shiny = parts[9] == "S"
	pokemon.level = clampi(int(parts[10]), 1, MAX_LEVEL) if parts[10].is_valid_int() else 100
	pokemon.dynamax_level = 10
	var tail: PackedStringArray = (parts[11] if parts.size() > 11 else "").split(",")
	pokemon.friendship = clampi(int(tail[0]), 0, 255) if tail[0].is_valid_int() else 255
	if tail.size() > 2 and not tail[2].is_empty():
		pokemon.ball = BattleUtils.to_id(tail[2])
	if tail.size() > 3:
		pokemon.gigantamax = tail[3] == "G"
	if tail.size() > 4 and tail[4].is_valid_int():
		pokemon.dynamax_level = clampi(int(tail[4]), 0, 10)
	if tail.size() > 5:
		pokemon.tera_type = tail[5]
	pokemon.experience = pokemon.experience_at(pokemon.level)
	pokemon.met_level = pokemon.level
	pokemon.restore_pp()
	pokemon.hp = pokemon.max_hp()
	return pokemon


func _fit_moves() -> void:
	while moves.size() > MAX_MOVES:
		moves.remove_at(moves.size() - 1)
	var count: int = moves.size()
	var old: int = move_pp.size()
	pp_ups.resize(count)
	move_pp.resize(count)
	for i: int in range(old, count):
		move_pp[i] = move_max_pp(i)


static func _stat_list(values: Dictionary[String, int], fallback: int) -> Array:
	var list: Array = []
	for id: String in STATS:
		list.append(int(values.get(id, fallback)))
	return list


static func _read_stats(value: Variant, into: Dictionary[String, int], top: int) -> void:
	if value is Array or value is PackedInt32Array:
		var index: int = 0
		for entry: Variant in value:
			if index < STATS.size() and (entry is int or entry is float):
				into[STATS[index]] = clampi(int(entry), 0, top)
			index += 1
	elif value is Dictionary:
		for id: String in STATS:
			var entry: Variant = (value as Dictionary).get(id)
			if entry is int or entry is float:
				into[id] = clampi(int(entry), 0, top)


static func _pack_stats(values: Dictionary[String, int], skipped: int) -> String:
	var texts: PackedStringArray = PackedStringArray()
	var any: bool = false
	for id: String in STATS:
		var value: int = int(values.get(id, skipped))
		any = any or value != skipped
		texts.append("" if value == skipped else str(value))
	return ",".join(texts) if any else ""


static func _unpack_stats(text: String, into: Dictionary[String, int], empty: int, top: int) -> void:
	for id: String in STATS:
		into[id] = empty
	if text.is_empty():
		return
	var values: PackedStringArray = text.split(",")
	for i: int in mini(values.size(), STATS.size()):
		into[STATS[i]] = clampi(int(values[i]), 0, top) if values[i].is_valid_int() else empty


static func _pack_name(text: String) -> String:
	var result: String = ""
	for i: int in text.length():
		var code: int = text.unicode_at(i)
		if (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122):
			result += char(code)
	return result


static func _pack_text(text: String) -> String:
	return text.replace("|", "").replace("]", "").replace(",", "")


static func _text(value: Variant, fallback: String) -> String:
	return String(value) if value is String or value is StringName else fallback


static func _int(value: Variant, fallback: int) -> int:
	return int(value) if value is int or value is float else fallback


static func _bool(value: Variant, fallback: bool) -> bool:
	return bool(value) if value is bool else fallback


static func _int_list(value: Variant, count: int, fallback: int) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	result.resize(count)
	result.fill(fallback)
	if value is Array or value is PackedInt32Array:
		var index: int = 0
		for entry: Variant in value:
			if index < count and (entry is int or entry is float):
				result[index] = int(entry)
			index += 1
	return result
