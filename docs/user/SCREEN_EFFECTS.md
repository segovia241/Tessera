# Screen effects

Optional effects drawn over the map, for a look closer to a diorama than to the original game. They
are on by default, and only the map gets them: menus, messages, battles and
every other screen stay as they are.

| Effect | What it does |
|---|---|
| **Light of the hour** | Outdoors the map takes the light of the time of day: warm at dawn and dusk, soft blue at night. At night the lights placed on the map glow |
| **Mood of the weather** | Outdoors the map's weather changes the rest: rain and storms darken and mute the colours under an even sky, fog flattens them, snow cools them. Harsh sun is drawn by the effects themselves: the midtones brighten and warm a little, breathing slowly, with faint rays, instead of the weather's yellow tint |
| **Cloud shadows** | Soft shadows drift slowly over the ground; they stay on the map while you walk |
| **Vivid colours** | A little more saturation |
| **Glow** | The brightest parts of the picture glow around |
| **Vignette** | The corners of the screen darken |

## Turning them on and off

They are on by default. The debug menu (F6, or the start menu's Debug entry in a debug build) has
an **Effects** section: **Screen effects** turns everything on or off, and each effect has its own
entry showing whether it is on. The choice is kept with the player's options. They are not on the
options screen.

## The hour and the lights

The hour is the device's clock, as in Black 2 / White 2. The debug menu's Effects section has
**Hour** to look at 6, 12, 18 or 22 o'clock without waiting, **Light of the hour** to turn the
whole thing off, and **Weather** to look at the map in rain, a storm, fog, snow and the other
weathers (each press fades to the next one, then back to the map's own; it lasts until you change
map).

- Each map says how it is lit, in its properties (in Tessera: the map's properties, **Music and
  weather**; in Godot: the map's Properties resource, Environment):
  - **Light**: *By kind of place* (the default: Indoors and Underwater maps as indoors,
    Underground ones as caves, the rest as outdoors), *Outdoors* (the hour's tint and cloud
    shadows), *Indoors* (neither, and no glow: an indoor map's light floors would wash out;
    `indoor_bloom` in the effects scene gives it back) or *Cave* (darker, the same at any hour: its own tint and a
    stronger vignette, `underground_tint` and `underground_vignette` in the effects scene).
  - **Screen effects**: off, the map gets no effect at all, as the art was drawn.
- For a street lamp or a window, add a **TesseraLight** node to the map where the light is and set
  its **Radius** (map pixels), **Colour** and **Energy**. The sixteen lights nearest to the view
  are drawn.
- For a lit window or a shop's glass door, add a **TesseraWindowLight** node: put it on the top-left
  corner of the glass and set its **Size** to the glass (the editor shows the rectangle). At dusk and
  night the glass shines, its light falls on the wall around it (**Halo**) and on the ground in front
  of the building as a soft pool: **Drop** is how many pixels below the glass the ground starts,
  **Throw Length**, **Throw Spread** and **Throw Energy** its reach, width and strength. By day it is
  faint (**Window Day** in the effects scene, 0.2). Oldale Town in the Pokémon template has them on
  the mart, the Pokémon Center and the houses.

## Changing how they look

Open `addons/tessera_runtime/effects/screen_effects.tscn` and select its root node: every strength
is a property there (the gradient of the day's tint, from midnight to midnight, when the lights
come on and how much the tint calms the colour boost; what each weather does, a mood each in
**Weather Moods**; the clouds' strength, size, cover, softness,
wind and colour; saturation, contrast and brightness; the glow's strength, threshold and radius; the
vignette's strength). The cloud shapes are the noise texture of the `Screen` node's material. The
layer is number 1: over the map, under everything else.

A game can keep its own look without touching that file: make a scene that inherits it (in the
editor, New Inherited Scene), change the values there, and name it in the project setting
`tessera/effects/scene`. A missing or empty setting uses Tessera's. Kuronia does this
(`addons/tessera_kuronia/effects/kuronia_screen_effects.tscn`, set by its project template): a darker
night, and a calmer day that keeps its bright art as drawn. Tessera's glow (strength 1.2 from 0.66)
and saturation 1.1 suit darker art; on art as light as Kuronia's they turn light paths and roofs
orange and push about a fifth of the screen to a full channel at noon. Kuronia's scene uses
saturation 1.03, contrast and brightness 1.02, a glow of 0.45 from 0.84, vignette 0.16, cloud shadows
0.32, gently warm mornings and afternoons, a dusk of (0.98, 0.88, 0.79), its own weather moods and a
smaller harsh sun lift (0.25). A game whose art is light can start from those values.

## Limits

- The game is drawn at 640x360 and stretched, so the effects work on game pixels.
- The map is 2D: there are no shadows cast by buildings or trees and no perspective. A light is a
  round glow that gives the map its colours back; it casts no shadows.
- A miniature (tilt shift) blur and a heat haze were tried and taken out: at this resolution they
  only made the picture blurry.
