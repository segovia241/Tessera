class_name TBattleFixtures
extends RefCounted
## Teams and helpers shared by the battle tests. Items, abilities and EVs never appear in the
## scripted protocol, so finding them in what a peer received means a leak.

const TEAM_A: String = """Sparky (Pikachu) @ Light Ball
Ability: Static
Level: 50
EVs: 252 SpA / 4 SpD / 252 Spe
- Thunderbolt
- Quick Attack
- Iron Tail
- Volt Tackle

Blaze (Charizard) @ Charcoal
Ability: Blaze
Level: 50
- Flamethrower
- Air Slash

Shell (Blastoise) @ Mystic Water
Ability: Torrent
Level: 50
- Surf
- Ice Beam
"""

const TEAM_B: String = """Gengar @ Spell Tag
Ability: Cursed Body
Level: 50
EVs: 4 HP / 252 SpA / 252 Spe
- Shadow Ball
- Sludge Bomb

Rocky (Golem) @ Hard Stone
Ability: Sturdy
Level: 50
- Earthquake
- Rock Slide

Lapras @ Never-Melt Ice
Ability: Water Absorb
Level: 50
- Blizzard
- Hydro Pump
"""

const SECRETS_A: PackedStringArray = ["Light Ball", "lightball", "Charcoal", "charcoal", "Mystic Water", "mysticwater", "252 SpA / 4 SpD"]
const SECRETS_B: PackedStringArray = ["Spell Tag", "spelltag", "Hard Stone", "hardstone", "Never-Melt Ice", "nevermeltice", "4 HP / 252 SpA"]


## Exact "hp/max" strings a side's members can show, which only that side may see.
static func exact_hp_texts(team: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for mon: TScriptedBattleBackend.Mon in TScriptedBattleBackend.parse_team(team):
		for hp: int in range(1, mon.max_hp + 1):
			result.append("|%d/%d" % [hp, mon.max_hp])
	return result


static func secrets_of(side: String) -> PackedStringArray:
	var result: PackedStringArray = (SECRETS_A if side == "p1" else SECRETS_B).duplicate()
	result.append_array(exact_hp_texts(TEAM_A if side == "p1" else TEAM_B))
	return result


static func find_any(haystack: String, needles: PackedStringArray) -> String:
	for needle: String in needles:
		if haystack.contains(needle):
			return needle
	return ""


const PARTNER_A: String = """Volt (Raichu) @ Expert Belt
Ability: Static
Level: 50
EVs: 252 Atk / 4 SpD / 252 Spe
- Thunderbolt
- Brick Break

Flare (Arcanine) @ Muscle Band
Ability: Intimidate
Level: 50
- Flare Blitz
- Extreme Speed
"""

const PARTNER_B: String = """Mind (Alakazam) @ Wise Glasses
Ability: Synchronize
Level: 50
EVs: 4 Def / 252 SpA / 252 SpD
- Psychic
- Shadow Ball

Pebble (Onix) @ Silk Scarf
Ability: Sturdy
Level: 50
- Rock Slide
- Iron Tail
"""

const SECRETS_PARTNER_A: PackedStringArray = ["Expert Belt", "expertbelt", "Muscle Band", "muscleband", "brickbreak", "flareblitz", "intimidate"]
const SECRETS_PARTNER_B: PackedStringArray = ["Wise Glasses", "wiseglasses", "Silk Scarf", "silkscarf", "shadowball", "rockslide", "synchronize"]
