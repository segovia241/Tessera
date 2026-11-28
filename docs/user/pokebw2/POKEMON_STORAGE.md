# Pokémon storage (PC boxes)

The PC of the Pokémon Centers opens the storage system, as in the latest games (Sword / Shield,
Scarlet / Violet) with the art of Black 2 / White 2.

## In the game

- **24 boxes of 30** (6 by 5). A box keeps the places you give your Pokémon: taking one out leaves a gap.
- **Three cursors**, switched with **Y**:
  - **red (Select)**: A on a Pokémon opens Move, Summary, Release.
  - **blue (Move)**: A picks a Pokémon up, A puts it down; on another Pokémon they change places.
  - **green (Group move)**: A marks a corner, move to stretch a rectangle, A picks them all up (they follow the cursor); A puts
    the group down with the same shape where every slot is free.
- **L / R**, or left / right on the box name, change box. **X** shows every box with how many Pokémon
  it holds.
- **A on the box name**: rename the box or change its wallpaper (the 24 of Black 2 / White 2).
- The party is the column on the left: Pokémon move between it and the boxes. You always keep a
  Pokémon able to battle.
- A Pokémon caught with a full party goes to the first free slot.

## In a map

The PC is an event (an actor without a sprite) on the PC's cell, with this script:

```
script PokemonCenter_PC {
    lockall
    msgbox("CENTER_PC_BOOT")
    msgbox("CENTER_PC_OPENED")
    special(ShowPokemonStorageSystemPC)
    releaseall
}
```

`special(ShowPokemonStorageSystemPC)` opens the screen and waits until it closes. Any event can use it.

## Restyling

The screen is `screens/box_screen.tscn` of the project (copied from the module): every part is a
plain Godot node reached through the exported properties of `TBoxScreen` (party and box slots,
wallpaper, box name, Pokémon panel, menu, box list). Move them, change their styles, fonts and
colours, or replace the slot scene (`box_slot.tscn`: icon, cursor frame, selection frame). The
cursor colours of the three modes are `mode_colors`. Everything is drawn 1:1: icons (32x32 frames) and sprites are never resized, texts use the pixel fonts at their own size (power_clear 26 and power_green_small 18 on labels at scale 0.5). The background is a still tile. Warnings and questions show in the screen's own message box.
