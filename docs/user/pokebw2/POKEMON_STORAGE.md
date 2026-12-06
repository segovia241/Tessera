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

A game can go further without touching the scripts: give the slots and the screen their own icon
provider (`TBoxSlot.provider`, `TBoxScreen.sprites`; icons are cut by the provider's frame count, so
a one-frame icon of any size works), show the name and level on a party card (`name_label`,
`level_label`, `level_format`), show only part of the wallpaper picture (`wallpaper_region`) and its name banner elsewhere
(`wallpaper_header`, `wallpaper_header_region`), hide the whole Pokémon panel on an empty slot (`info_group`), write
the panel's lines with other text keys (`level_format`, `item_format`, `ability_format`,
`nature_format`) make the box list from an entry scene (`box_list_entry`, a `TBoxListEntry`
with name, count, fill bar and current frame), and let the box's Wallpaper option open a picker of
every wallpaper (`wallpaper_picker`, `wallpaper_picker_grid`, `wallpaper_entry`: a
`TBoxWallpaperEntry` showing a part of each picture; the wallpaper under the cursor shows on the box
at once, A keeps it, B puts the old one back, `hidden_while_picking` hides parts meanwhile; without a
picker the option goes to the next wallpaper). Kuronia's `kuronia_box_screen.tscn` uses all of them.
