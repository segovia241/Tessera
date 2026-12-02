# Evolution

## When

`TBw2Evolution` (addons/tessera_pokebw2/evolution) reads when a species evolves from the Dex: each
evolution's `evo_type`, `evo_level`, `evo_item`, `evo_move`, `evo_condition` and gender.

- By level: its level reached; `levelFriendship` (friendship 220 or more); `levelHold` (holding the
  item); `levelMove` (knowing the move); "during the day" / "at night" use B2W2's day period. An
  Everstone held stops it.
- By item (`useItem`): the evolution stones from the bag (field effect `bw2_field_20`): the party
  screen asks for a Pokémon; one the stone does nothing to gets "It won't have any effect.".
- Trades and the other kinds are not done.
- Regional forms: an evolution the Dex marks with a region (`evoRegion`: Raichu, Exeggutor and
  Marowak of Alola, Weezing and Mr. Mime of Galar) happens only on a map whose region
  (`TRegions.current`, docs/dev/REGIONS.md) has that region's forms in its Regional evolutions field
  (`evolution_forms`, `TBw2Evolution.REGION_FORMS_KEY`), and there it comes before the evolution
  with no region done the same way. Elsewhere the usual form, as Sun and Moon or Sword and Shield
  outside their regions. Cubone in Alola becomes Marowak of Alola only at night (its condition), the
  usual Marowak by day. A project changes where an evolution happens with the evolved species'
  `evo_region` (the Creatures module's Evolution page: Any region or Only in Alola, Galar...): "" makes
  it happen anywhere (after the evolutions of the region, in the Dex's order). Measured in the test game (2026-12-01): a Thunder Stone from the Bag made
  Pikachu Raichu on Route 101 (region Hoenn, no regional forms) and Raichu of Alola in Oldale Town
  (region Alola). Test: `tests/pokebw2/test_evolution_regions.gd`. The message names the species,
  not the form: "Your Pikachu evolved into Raichu!" for both (`TPokemon.base_species`); a Pokémon
  with no nickname is shown by its species everywhere (`TPokemon.display_name`), as the games do.

After a battle won or a capture, each member that grew a level in it and can evolve goes through the
scene before the field comes back. With the flag `FLAG_BATTLE_EVOLUTION` (off by default, as
NoomEngine's `battle_evolution`) it evolves right after its level-up message, over the battle: the
simulator's Pokémon becomes the new species (`TBw2WildEngine.evolve_member`: species, HP, moves) and
the field shows it.

`evolve` changes the species (a nickname equal to the old species name follows the new one, the HP
keep the damage, the ability keeps its slot) and returns the moves the new species learns at its
level, which the scene teaches with `TBw2MoveLearning`.

## Fusions

`TBw2Fusion` (addons/tessera_pokebw2/evolution/t_bw2_fusion.gd): a species takes another Pokémon of the
party into itself with a key item, out of battle.

| Base | Partner | Item | Becomes | Moves while fused |
|---|---|---|---|---|
| Kyurem | Reshiram | DNA Splicers | Kyurem-White | Glaciate → Ice Burn, Scary Face → Fusion Flare |
| Kyurem | Zekrom | DNA Splicers | Kyurem-Black | Glaciate → Freeze Shock, Scary Face → Fusion Bolt |
| Necrozma | Solgaleo | N-Solarizer | Necrozma-Dusk-Mane | — |
| Necrozma | Lunala | N-Lunarizer | Necrozma-Dawn-Wings | — |
| Calyrex | Glastrier | Reins of Unity | Calyrex-Ice | Confusion → Glacial Lance |
| Calyrex | Spectrier | Reins of Unity | Calyrex-Shadow | Confusion → Astral Barrage |

Tessera's table is `addons/tessera_pokebw2/species/fusions.json`; a project's list for a species is
its `fusions` field (the Creatures module's Fusion page), which replaces Tessera's. Using the item
from the Bag (`TItemUse`, field effect `bw2_field_28`, B2W2's DNA Splicers; `TBw2Items` gives it to any
item a fusion uses) asks for the Pokémon, then for the partner, on the party screen. The partner
leaves the party and is kept inside the fused Pokémon (`TPokemon.fused`, its save shape with
`fused_from`, saved with it); the moves of `moves` change, with full PP. The item on the fused
Pokémon separates them when the party has room (else "There's no room in your party to separate
them."). Key items: never used up. The N-Solarizer, N-Lunarizer and Reins of Unity are not B2W2's:
they are in `items/data/items_newer.json` (no icon).

Not done: B2W2's fusion animation (the screen shows only the message); Kyurem's moves change as in
B2W2, Necrozma's not at all, Calyrex's as Sword and Shield's Confusion only. Tried in the test game
(2026-12-01): the DNA Splicers from the Bag fused Kyurem and Zekrom into Kyurem-Black (Freeze Shock,
Fusion Bolt) and separated them. Tests: `tests/pokebw2/test_fusion.gd`.

## The scene

`TBw2EvolutionScreen` follows `shinka_demo.c`, `shinka_demo_view.c` and `shinka_demo_effect.c` frame
by frame (60 a second), on the DS's 256x192 top screen scaled to the screen's height:

- From black (16 frames), six black curtains part into the bars (130 frames; the cell animations
  `00.nanr` exported to `art/evolution/curtains.json`, the bars from the BG `04.nscr`/`05`/`03`).
  Behind, Pokémon Essentials' evolution background (`background.png`, 512x384, covering the screen;
  B2W2's own backdrop is plain white, kept as `background_bw2.png`). "What? X is evolving!".
- Its cry, then the evolution music. The sprite turns white (16 frames), waits 8, and its 18 by 18
  pieces (`TBw2EvolutionPieces`, a port of `EvolutionDemoPieces_Move`) take their colors back (31
  frames), fly up two a frame into a helix spinning faster for 100 frames and slower from 200 to 240,
  turn white, swap for the new form's two a frame from the middle rows out, and fly back two a frame.
- 30 frames after they are home, the light columns (the effect's 3D model, 101 frames, forward 5 a
  frame, held 3, back 2) grow; held, the new form shows white, then fades in over 32 frames and cries
  30 frames later.
- Sparkles from the start (textures with a flipped repeat drawn mirrored, as the DS does, so a quarter
  glow is a whole one) (`TBw2EvolutionParticles`: the SPL emitters of `particles.json` started on
  `sParticleEvents`' frames, 0, 500, 755 and 783).
- B while the pieces fly stops it (not with a stone): sparkles stop in 30 frames, the columns play at
  once, and the old form comes back. "Huh? X stopped evolving!".
- Evolved: fanfare, "Congratulations! Your X evolved into Y!", then its new moves.

`tools/pokebw2/import_evolution_art.py` builds `addons/tessera_pokebw2/art/evolution/` from pokebw2's
extracted `res/graphics/evolution_demo`. The light columns are drawn as glowing bands with the
model's streak texture (the model's own animations are not converted). No B2W2 audio is extracted:
the music and fanfare are Pokémon Essentials' and the scene's sound effects are left out.

## Learning a move

`TBw2MoveLearning.learn` is B2W2's `move_learning` flow: with room, "X learned Y!"; with four moves,
"X wants to learn the move Y. / However, X already knows four moves. / Should a move be deleted and
replaced with Y?" with FORGET / KEEP OLD MOVES. FORGET opens the summary in its forget mode
(`forget_move`: the moves page with the details and the new move as a fifth row; Interact picks,
Cancel backs out); the move picked goes ("1, 2, and... ... ... Ta-da! / X forgot how to use Z. /
And... / X learned how to use Y!"). Keeping or backing out asks "Give up on learning the move Y?".

The music playing when the scene opens (the victory music after a battle) fades out over 30 frames
and stops before the scene starts, as `evolution_demo.c` (`GFL_SndBGMFadeOut(30)`); it plays again
when the scene closes.

The scene comes over whatever was on the screen with a fade to black (16 frames) and gives it back
with a fade from black. B stops the evolution with one press at any moment while the Pokémon is
evolving: the press is kept until the pieces fly, which is when B2W2 lets it stop. Stopped, the
pieces stay where they are, turn white and the old form shows again at once (as B2W2: white pieces
count as back), instead of after the whole flight.
