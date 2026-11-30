# Making a UI

Every UI we make (a screen, a window, a panel, a pop-up) is a native Godot scene that someone can
open in the editor and redesign:

- The design is in the `.tscn`: every part is a node placed by hand, with its texture, its font
  and its text there to see and to change. Nothing visible is built or drawn from code.
- Highly customizable: whoever changes the design moves, resizes, restyles, removes or adds nodes
  without touching a script. The script only fills the nodes it is given through exported
  properties, and skips the ones left empty.
- No `@tool` to build or preview the UI: a scene that needs its script running in the editor is
  harder to edit for someone who only wants to change the design. The scene holds sample texts so
  it already looks like the real thing when opened.
- A part that repeats is a scene of its own, instanced as many times as needed.
- The scene is made and looked at first (an image of it, on the screen it belongs to), and only
  once its design is accepted is it wired to the game.
