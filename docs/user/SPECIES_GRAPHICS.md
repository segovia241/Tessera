# Species graphics

In a Pokémon project, the editor's **Species** tab opens the species graphics editor. There you
change, for any species and any of its forms, the sprites and the cry the game uses.

1. Search the species on the left by name or number (`pika`, `25`, `#025`).
2. Pick a form (Normal, Mega, Alola, Gigantamax...), Male / Female when the species has sexes, and
   turn **Shiny** on to edit the shiny versions.
3. Each card shows what the game shows now, animated: **Front sprite**, **Back sprite**, **Icon**
   and **Overworld** (walking in its four directions). Under it, where it comes from: your project,
   Tessera's default, or the variant the game falls back to when that one has none of its own.
4. **Choose a file...** or drop a file on a card. The **Cry** card takes OGG, WAV or MP3 and plays it.
5. **Save** writes everything into the project. Open the project in Godot once so it imports the
   new files. **Discard** forgets the changes.

| Card | Accepts | Becomes |
|---|---|---|
| Front / back | GIF (its own delays), a sprite sheet PNG (frame size and ticks per frame are shown to adjust; cells are guessed square), or a single PNG (a still sprite) | `assets/bw2/pokemon/animated/<id>/front.png` (or `back`, with `_female` / `_shiny`) and the timeline `front.json` |
| Icon | PNG or GIF with two square frames in a row, or one square frame (doubled) | `assets/bw2/pokemon/icons/<id>.png` (same suffixes) |
| Overworld | PNG with six square frames in a row: down, down, up, up, left, left (right is left mirrored) | `assets/pokemon/overworld/<id>/normal.png` (`shiny`, `female`, `female_shiny`) |
| Cry | OGG, WAV, MP3 | `assets/pokemon/cries/<id>.ogg` (or `.wav`, `.mp3`) |

- `<id>` is the form's id: `pikachu`, `charizardmegax`, `charizardgmax`.
- Front and back sprites share one timeline between normal, shiny, male and female: a variant must
  have the same frame size and number of frames as the others of that sprite, or it is refused.
- The trash button removes a variant from the project; the game then uses the next one it finds
  (shiny → normal, female → male, a form → its base species), and Tessera's default last.
