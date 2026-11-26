# Character sheets

Every character (TesseraActor, TesseraPlayer) is drawn from one PNG in this layout:

```
           column 0     column 1        column 2
row 0      down stand   down step A     down step B
row 1      up stand     up step A       up step B
row 2      left stand   left step A     left step B
row 3      right stand  right step A    right step B
row 4      down stand   down run A      down run B      (rows 4-7 are optional:
row 5      up stand     up run A        up run B         the running frames, in
row 6      left stand   left run A      left run B       the same order)
row 7      right stand  right run A     right run B
```

- **Frames are square** and all the same size: 16x16 in the base template, 32x32 for the Black 2 /
  White 2 characters. A sheet is 3 frames wide and 4 or 8 frames tall, and since frames are square
  Tessera knows which from its size.
- **Directions** go in the order of Tessera's directions: down, up, left, right. Right is its own row:
  draw it, or copy the left row flipped.
- **Step A and step B** alternate on every step; the standing frame is shown between steps and while
  still.
- **Running rows** are used while the character runs. A sheet without them runs with its walking rows.
  Column 0 of a running row is the passing frame between two strides (not the standing pose): each
  tile shows the stride for five eighths of the step and the passing frame for the rest, as Pokémon
  Emerald and NoomEngine do (5 and 3 ticks of the 8 a tile takes), and the running row stays on
  between one tile and the next, so the standing pose only appears when the character stops.
- **Depth**: characters are sorted by their feet, so one standing further down the screen is drawn
  in front of one standing above it. The map turns on Y sorting on the node that holds them.
- The character's feet go at the bottom center of the frame: the frame is drawn standing on the bottom
  center of its cell, so a 32x32 frame on 16x16 tiles overhangs by half a tile on each side and a tile
  and a half upwards.
- Transparent pixels are transparent; there is no key color.

An object that does not walk (a Poké Ball, a sign with a picture) can use the same frame in every cell.

## Surfing sheet

A character that surfs wears a second sheet with the same layout and only the 4 walking rows (one
frame per direction is enough: repeat it in the 3 columns). Name it like the walking sheet plus
`_surf` and put it beside it (`nate.png` and `nate_surf.png`), or set **Surf Sheet** on the character.
Without one, the character surfs in its walking sheet. What it rides on is **Surf Mount**: 3 square
frames side by side (down, up, left; right is left flipped); Pokémon projects give everyone the
Pokémon of Black 2 and White 2. See `SURF.md`.
