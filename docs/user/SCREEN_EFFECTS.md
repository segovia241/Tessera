# Screen effects

Optional effects drawn over the map, for a look closer to a diorama than to the original game. They
are on by default, and only the map gets them: menus, messages, battles and
every other screen stay as they are.

| Effect | What it does |
|---|---|
| **Cloud shadows** | Soft shadows drift slowly over the ground; they stay on the map while you walk |
| **Vivid colours** | More saturation and a little more contrast and brightness |
| **Glow** | The brightest parts of the picture glow around |
| **Vignette** | The corners of the screen darken |

## Turning them on and off

They are on by default. The debug menu (F6, or the start menu's Debug entry in a debug build) has
an **Effects** section: **Screen effects** turns everything on or off, and each effect has its own
entry showing whether it is on. The choice is kept with the player's options. They are not on the
options screen.

## Changing how they look

Open `addons/tessera_runtime/effects/screen_effects.tscn` and select its root node: every strength
is a property there (the clouds' strength, size, cover, softness,
wind and colour; saturation, contrast and brightness; the glow's strength, threshold and radius; the
vignette's strength). The cloud shapes are the noise texture of the `Screen` node's material. The
layer is number 1: over the map, under everything else.

## Limits

- The game is drawn at 640x360 and stretched, so the effects work on game pixels.
- The map is 2D: there are no shadows cast by buildings or trees, no perspective and no lights at
  night. Those need a 3D map or light sources placed on the map.
- A miniature (tilt shift) blur was tried and taken out: at this resolution it only looked blurry.
