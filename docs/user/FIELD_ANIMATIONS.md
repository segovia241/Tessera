# Field animations

Short animations of the player on the map: holding up an item that was found or received, and
using a Pokémon's move on the map (Surf) with the Pokémon's cut-in.

## Poses

A pose is a strip of frames drawn instead of the walking frames, played once and held until it
ends. Each pose has a sheet beside the player's walking sheet, named like it plus a suffix:

| Pose | Sheet | When |
|---|---|---|
| `field_move` | `<sheet>_field_move.png` (Nate: `nate_field_move.png`), 4 frames | Before the cut-in of a field move (Surf) |
| `item_use` | `<sheet>_item_use.png`, 2 frames | `finditem`, `giveitem`, `itemuseanim` |

Frames are square, as tall as the strip, in the order they play; the character looks at the
screen. A player without the sheet simply skips the pose. Pokémon projects include Nate's and
Rosa's in `assets/bw2/characters/`. To draw your own, keep the same frame size as the walking sheet
and the same number of frames, or change the pose's `.tres` (frames, ticks, lift) in
`addons/tessera_pokebw2/field/poses/`.

## Items

When the player finds or receives an item (`finditem`, `giveitem`) the player raises it, with the
item's icon rising over the head, while the message prints. Nothing is raised while surfing. In a
script, `itemuseanim(ITEM)` does the same and `playerposeend` ends it.

## Field moves (Pokémon projects)

After "<Pokémon> used Surf!" the player raises a Poké Ball, the screen fades to white and back, and
a band crosses the screen: the Pokémon comes in from the right, stays while its cry plays, and
leaves to the left. Then the Pokémon appears on the water.

- From a script: `fieldmoveanim(SLOT)` plays all of it with the party Pokémon in SLOT (0 is the first),
  `playhmcutineffect(SLOT)` only the cut-in.
- The cut-in is a screen of your game (`res://screens/field_move_cut_in/` in a created project):
  change its colours, band, sizes or timings in the scene. Debug menu: **Open a screen** →
  `field_move_cut_in`.
- Cries: put `<species id>.ogg` (or `.wav`) in `res://assets/pokemon/cries/` and the cut-in plays
  it. Tessera ships no cries.
