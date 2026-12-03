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
