# Kuronia palette

Kuronia's colours and look, taken from the two mockups the owner chose (2026-12-03): an Options
screen and a Trainer Card (`~/Documents/poke resources/ChatGPT Image Sep 8, 2026, 10_31_39 PM.png`
and `..._10_31_35 PM.png`). The colours were measured from those pictures (the mean of a flat area,
and the most used colours). The new KURONIA logo (white metal with a blue outline, `#00AAFF`) already
uses this palette's accent.

## Colours

| Name | Hex | Godot `Color` | Where the mockups use it |
|---|---|---|---|
| Ink | `#0B1014` | `Color(0.043, 0.063, 0.078)` | The deepest shadows, outlines, the background behind the panels. |
| Night | `#0F161B` | `Color(0.059, 0.086, 0.106)` | The top bar (clock, IR / ONLINE / WIRELESS) and the bottom bar (buttons), the side panel. |
| Panel | `#1A232A` | `Color(0.102, 0.137, 0.165)` | The rows of the options list. |
| Slate | `#35404B` | `Color(0.208, 0.251, 0.294)` | The Trainer Card's label plates (NAME, MONEY), the badge strip. |
| Deep blue | `#112F46` | `Color(0.067, 0.184, 0.275)` | Large blue areas behind art (the trainer's panel, the city). |
| Steel blue | `#2C4358` | `Color(0.173, 0.263, 0.345)` | Shades of the blue areas, the city and its halftone. |
| Haze | `#8DABC4` | `Color(0.553, 0.671, 0.769)` | Light blue mist, the clouds behind the city. |
| Accent | `#22A7FD` | `Color(0.133, 0.655, 0.992)` | The signature colour: the selected tab, the selected row's text and frame, short dashes, the script text, the stripe at the left of a heading. Used little, so it stands out. |
| Accent deep | `#0B699D` | `Color(0.043, 0.412, 0.616)` | The accent in shadow (a selected row's text on dark). |
| Silver | `#B4BDC9` | `Color(0.706, 0.741, 0.788)` | Grey silhouettes (the legendary on the card), quiet text. |
| Paper | `#E7ECF2` | `Color(0.906, 0.925, 0.949)` | The light grid paper the panels sit on. |
| White | `#F2F5F8` | `Color(0.949, 0.961, 0.973)` | Text on dark, values on paper, button circles. |

## The look

- Dark first: most of the screen is Ink, Night and Panel. The light Paper areas sit behind
  the dark plates, and the Accent marks what is selected or important.
- Slanted cuts: plates, tabs and panels are parallelograms (their sides lean about 15° from upright),
  never rounded. A heading has a short Accent stripe on its left.
- Short Accent dashes (about 20x4 px at 640x360) under a block of small text.
- Text: upper case and widely spaced for labels (`UNOVA REGION`, `IDEAS / PEOPLE / POKÉMON`); a
  thin handwritten script in Accent for one short phrase (`Keep going.`, `Same People. Different
  Horizons.`).
- Texture: a fine grid on the Paper; halftone dots and pixel skylines in Deep blue and Steel blue.
- Icons and buttons: white line icons; buttons as white circles with a dark letter.

## In the game

The title screen uses it (see README.md): a cool grade over the forest, cool light, the Accent glow
of the data key and of the logo, and Press Start on a slanted Night plate with an Accent stripe.

## The screens as built: dark blue, from BW2's structure (2026-12-07, fourth round)

Taken from pokebw2's options colours (measured from `tessera_pokebw2/art/bw2/ui/options/`: black screen,
charcoal rows with a rim, cyan text, navy selection, violet-grey buttons) and turned bluer than green,
with no yellow (the owner found it ugly). Neutrals are blue-tinted, one accent blue, one pale blue for
the marks. The tables that made the art are in `~/Documents/GitHub/TesseraTestKit/kuronia/`
(`theme_bw2.py`, then `theme_bluer.py`); the light version before them is in `backup_light_ui/`.

| Name | Hex | Used for |
|---|---|---|
| Screen | `#0E1626` | The screen, outlines of the buttons. |
| Grid | `#16263D` | The grid of the background. |
| Panel | `#0A111D` | The panel behind the list. |
| Row | `#1F2C45` | Rows, the help card, the band of the background. |
| Plate | `#263052` | Section and title plates, the row's lower lip, the empty slider. |
| Tab | `#38496B` | The name tab of a row. |
| Rim | `#5C9BD6` | The rim of rows and of the help card. |
| Accent | `#5CB8FF` | Arrows, filled sliders, the diagonal's line. |
| Accent deep | `#2A6AB0` | The shade of the accent and of text shadows. |
| Mark | `#8FD0FF` | The cursor, the stripe of the title and sections, the focused knob. |
| Pale | `#D6EBFF` | Values, outline of the selected row, icons of the buttons. |
| Selected row / tab | `#1F4A8A` / `#264B82` | The selected row. |
| Button / rim | `#33406A` / `#9FB0D6` | Buttons; the selected one `#1E5BB5` with a white rim. |

Text: names `#7FC4FF` (role `kuronia_ui_text`), values `#D6EBFF`, titles white, shadows `#1F4C86` or `#263052`.

Contrast (WCAG): Names on row 7.5:1; Names on tab 4.8:1; Names on selected tab 4.7:1; Names on selected row 4.7:1; Values on row 11.4:1; Values on selected 7.1:1; Title on plate 12.9:1; Button text on button 5.4:1; Button text on selected 3.5:1; Row rim on screen (graphic) 6.1:1; Row on screen (graphic) 1.3:1.
