# Species graphics

In a Pokémon project, the species graphics are the **Graphics** page of a species in the editor's
**Creatures** module. There you change, for any species and any of its forms, the sprites and the
cry the game uses.

1. Choose the species in the Creatures list (search by name or number: `pika`, `25`) and open its
   **Graphics** page.
2. Pick a form (Normal, Mega, Alola, Gigantamax...), Male / Female when the species has sexes, and
   turn **Shiny** on to edit the shiny versions.
3. The screen is laid out like the game uses them: **Front** and **Back** on the left, large and
   animated; **Icon**, **Overworld** (walking in its four directions) and **Cry** on the right, at
   their real size. Each card has a one-word tag of where the graphic comes from (Project, Tessera,
   Inherited when the game falls back to another variant, Unsaved, Empty); hover it for the file.
4. The folder button picks a file (hover it for the formats), or drop a file on a card. The play
   button plays the cry.
5. **Save** writes everything into the project. Open the project in Godot once so it imports the
   new files. **Discard** forgets the changes. What is still unsaved when you leave the Creatures
   module is saved then.

| Card | Accepts | Becomes |
|---|---|---|
| Front / back | GIF (its own delays), a sprite sheet PNG (frame size and ticks per frame are shown to adjust; cells are guessed square), or a single PNG (a still sprite) | `assets/bw2/pokemon/animated/<id>/front.png` (or `back`, with `_female` / `_shiny`) and the timeline `front.json` |
| Icon | PNG or GIF with two square frames in a row, or one square frame (doubled) | `assets/bw2/pokemon/icons/<id>.png` (same suffixes) |
| Overworld | PNG with six square frames in a row: down, down, up, up, left, left (right is left mirrored) | `assets/pokemon/overworld/<id>/normal.png` (`shiny`, `female`, `female_shiny`) |
| Footprint | PNG with one square print (B2W2's are 16x16) | `assets/bw2/pokemon/footprints/<id>.png` |
| Cry | OGG, WAV, MP3 | `assets/pokemon/cries/<id>.ogg` (or `.wav`, `.mp3`) |

The **Pokédex** page (next to Graphics) edits the species' entry: category and description in
English and Spanish, height (m), weight (kg), colour and body shape. Tessera ships Black 2 /
White 2's official entries for the first 649 species (in both languages) and Spanish ones for the
rest; a form without its own entry uses its base species'. Saving writes the project's
`data/pokedex/entries.json` (every species, so a Pokédex reads one file).

- `<id>` is the form's id: `pikachu`, `charizardmegax`, `charizardgmax`.
- Front and back sprites share one timeline between normal, shiny, male and female: a variant must
  have the same frame size and number of frames as the others of that sprite, or it is refused.
- When a variant is missing the game uses the one that exists, in this order: the one asked for,
  the same colour with the other sex, the other colour with the same sex, the last one; then the
  same for the base species of a form. So a species drawn only as female, or only in shiny, never
  shows the placeholder. The editor shows the same thing, tagged Inherited. The trash button
  removes a variant from the project and the next one in that order takes its place.

## Bulk import

**Bulk import** (at the bottom of the Graphics page) changes many species at once:

1. **Create the folder to fill**: pick where. Tessera writes `Tessera species/` with one folder per
   form of the species your project has (read from its battle dex, so species you add to the game
   get their folders too) (`0006 Charizard`, `0006 Charizard-Mega-X`...), a `README.txt` with the file names, and
   `_example/` with real files for Pikachu and Mega Charizard X.
2. Put files in the forms' folders, named as in the README:
   `<kind>[_female][_shiny][@<width>x<height>[@<ticks>]].<extension>`, kinds `front`, `back`,
   `icon`, `overworld`, `footprint` and `cry`. Examples: `front.gif`, `back_shiny@80x80.png`,
   `front@80x80@4.png`, `icon.png`, `overworld_shiny.png`, `cry.ogg`.
3. **Import a filled folder**: Tessera says how many files it found, imports them into the project
   (replacing what is there) in the background, several forms at once, with a progress bar and lists what it skipped and why (unknown folder or name, an image
   that does not fit its kind, a variant whose frames differ from the others of its sprite).

Tessera writes the timeline JSON of front and back sprites itself. A `front.json` / `back.json`
already in a form's folder (in the game's format) is used as it is for the PNG sheets of that
side. Empty folders and folders starting with `_` are ignored.
