# Wild encounters

In a Pokémon project, walking in tall grass and surfing meet wild Pokémon with the rules of Black 2
/ White 2: no encounter in the first steps on new grass, then a chance that climbs step by step, the
lead Pokémon's ability and Repel, and B2W2's transition before the battle.

## Give a map wild Pokémon

1. The map's properties must be **Pokémon map properties** (`TBw2MapProperties`; the maps of the
   Pokémon template already are). In the inspector, under **Battle**:
   - **Encounter Table**: the table's id, the name of its file without `.tres`.
   - **Wild Encounters**: on (off: no wild Pokémon while walking).
   - Under **Seasons**, **Season Encounter Tables** gives each season its own table (spring,
     summer, autumn, winter); an empty entry uses Encounter Table.
2. Paint where they appear on the map's **Behavior** layer (or with tiles whose `behavior` is one
   of these):
   - `tall_grass`: tall grass (Emerald's grass tiles already are).
   - `dark_grass`: dark grass; 40 % of its encounters are double battles when two of your Pokémon
     can fight.
   - `water`: surfing on it.
   - `encounter_floor`: a cave or indoor floor with wild Pokémon.
   To paint `dark_grass` and `encounter_floor` on the Behavior layer, the data tile set needs their
   tiles: regenerate it (`tools/maps/make_data_tiles.gd`, see `MAPS_AND_COLLISION.md`).

## Tables

A table is a `.tres` in `res://assets/encounters/` (`TBw2EncounterTable`). Create one in the
FileSystem dock (New Resource → TBw2EncounterTable) or copy one of the template's
(`route_102.tres`, `route_104.tres`, `test_map.tres`). For each kind it has a **rate** and its
**slots**:

| Kind | Slots and their chance | Rate |
|---|---|---|
| Grass | 12: 20, 20, 10, 10, 10, 10, 5, 5, 4, 4, 1, 1 % | 1..12 (below) |
| Dark grass | 12, the same | 1..12 |
| Surf | 5: 60, 30, 5, 4, 1 % | 1..12 |
| Shaking grass, rippling water, fishing | kept for later (`docs/dev/WILD_ENCOUNTERS.md`) | |

Each slot has a species (as Showdown names it: "Poochyena", "Basculin-Blue-Striped"), a lowest
and a highest level. In the editor's Wild Pokémon tab the species picker lists each species once;
when it has forms that can be met in the wild, the slot gets a **Form** picker: Normal, a regional
form (Rattata of Alola, Zorua of Hisui), Basculin's stripes, Deerling's seasons..., or **Random
form** (one of them at random each time). Mega, Primal, Gigantamax, Totem and battle-only forms are
never offered. A wild Pokémon of a regional form is named by its species ("Rattata"). The rate is one of B2W2's settings: the chance starts at 2 %, waits a few
steps and climbs to a maximum:

| Rate | Waits | Climbs | Up to |
|---|---|---|---|
| 1 (most routes) | 2 steps | +3 % every step | 14 % |
| 2 | 2 steps | +3 % every step | 20 % |
| 7 | 8 steps | +2 % every 18 steps | 8 % |
| 10 (B2W2's Surf) | 3 steps | +1 % every 12 steps | 8 % |

(The full list is `RATE_CONFIGS` in `t_bw2_encounter_table.gd`.) 0 means none of that kind.

## Importing tables

Tessera ships no game data; bring your own. The importer is a tool of Tessera's source folder
(the classes it uses, `TBw2EncounterImport`, are in your project too); run it there and copy the
tables into your project's `assets/encounters/`:

```
godot --headless --path . -s res://tools/pokebw2/import_encounters.gd -- <format> ...
```

- pokebw2's `res/field/encounters/<zone>.json`:
  `-- pokebw2 <file.json> <out folder> [--id my_route] [--version black2|white2]`.
  A file with seasons gives `my_route_spring.tres`... ; put them in Season Encounter Tables.
- pokeemerald's `src/data/wild_encounters.json`:
  `-- emerald <wild_encounters.json> <out folder>/my_route.tres --land MAP_ROUTE102 [--water MAP_PETALBURG_CITY]`.
  Emerald's grass gets rate 1 and its water rate 10.
- Wild held items, from pokebw2's `res/pokemon`: `-- held_items <res/pokemon> <out folder>/held_items.json`.
  Without this file wild Pokémon hold nothing.

## What changes the encounters

- The first Pokémon of the party: Illuminate, Arena Trap, No Guard double the chance; Stench,
  White Smoke, Quick Feet halve it (Sand Veil in a sandstorm, Snow Cloak in snow); holding a Cleanse
  Tag or Pure Incense leaves 2/3. Half of the time: Intimidate and Keen Eye keep away Pokémon 5 or
  more levels below it, Pressure, Hustle and Vital Spirit make them stronger, Synchronize gives its
  nature, Magnet Pull and Static prefer Steel and Electric ones. Cute Charm (2/3 of the time) gives
  the other gender. Compound Eyes makes held items likelier.
- Repel: while the variable `VAR_REPEL_STEP_COUNT` is above 0, Pokémon weaker than your first
  healthy one do not appear; it goes down one each step. Set it from a script (`setvar
  VAR_REPEL_STEP_COUNT 100`); Repel items in the bag come later.
- A companion (`actorpairset`) makes every encounter a double battle.
- The Shiny Charm in the bag triples the shiny chance.
- The flag `FLAG_NO_ENCOUNTERS` (off by default) turns them all off: `setflag FLAG_NO_ENCOUNTERS`.

## Testing

- Debug menu (F6) → **Wild encounters**: **Wild battle now**, the on/off switch, **This map's
  table** (each slot with its chance) and the current chance. **Open a screen** →
  `encounter_transition` shows each transition.

## The transition

The screen effect is a scene, copied into your project at
`res://screens/encounter_transition/bw2_encounter_transition.tscn`: change its colours and the
timings in the inspector (flashes, the grass zoom and turn, the water drops, the cave cells). In
multiplayer each player meets wild Pokémon on their own computer; other players never start one for
you.
