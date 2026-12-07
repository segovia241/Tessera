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
- **Releasing** is Emerald's (`pokemon_storage_system.c`, `Task_ReleaseMon`): after Yes the icon
  shrinks to 1/16 of its size over 120 frames (`sAffineAnim_ReleaseMon_Release`, 2/256 a frame,
  about its centre) and disappears; then "{Pokémon} was released." and "Bye-bye, {Pokémon}!" each
  wait for a key, and a party slot closes its gap after them. Neither Emerald nor Black 2 (whose
  `Box2PokeFree_Shrink` shrinks it in 40 frames) plays a cry; `release_cry` on the screen adds one.
  `release_frames` and `release_end_scale` change the time and the end size.

### By touch

The on-screen pad is hidden on this screen (as on every screen). With a finger:

- a tap on a slot or a party card moves the cursor there and does what A does: in the red mode it
  opens the Pokémon's menu (its entries are tapped too; a tap outside it closes it);
- in the blue mode a finger pressed on a Pokémon lifts it and drops it where it is let go; a tap
  lifts it and a second tap puts it down;
- in the green mode a finger dragged over the box stretches the rectangle and picks it up when it
  lifts (or a tap on each corner);
- the buttons of the screen do what their keys do: `back_button` (B), `mode_button` (Y),
  `list_button` (X), `previous_button` and `next_button` (the box before and after),
  `header_button` (the box's name: rename, wallpaper);
- in the box list a tap on a box goes there, in the wallpaper picker a tap shows a wallpaper and a
  second tap on it keeps it; a tap outside either closes it as B; a tap closes a message.

### Sounds

The screen plays the Options screen's sounds (pokebw2's, rendered): `move_sound` (`select1`) when
the cursor, the box or a list's cursor moves, `choose_sound` (`decide1`) on A, a tap or a menu entry
chosen, `cancel_sound` (`cancel1`) when something is put back or a list or menu closes with B, and
`close_sound` (`cancel1`) when the screen closes. The module's and Kuronia's scenes set them.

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
The touch buttons (`Touch` group) are plain `Button`s with empty styles laid over what they stand for
(Kuronia's: the mode pill, the box's arrows and name, X and B in the bottom bar); the module's scene
has them over the mode, the arrows and the box's name, and no Back button (B on a pad or keyboard).
