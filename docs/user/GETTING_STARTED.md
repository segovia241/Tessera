# Getting started

Tessera makes grid RPGs. Every game you create is a normal Godot project: you can keep working on it
in Tessera, open it in the Godot editor, or both.

## Your projects

When Tessera starts you see **Your projects**, newest first. Each card shows the project name, its
folder and when you last opened it.

- **Open**: tap or click the card.
- **Export as .zip**: the share icon on the card. The zip contains the whole project (without
  Godot's `.godot` cache folder), ready to send to someone or to keep as a backup.
- **Delete**: the trash icon. Tessera asks first, then deletes the project folder and everything in
  it. This cannot be undone, so export a zip first if you are not sure.

## Create a project

1. Press **New project** (on a phone, the round **+** button at the bottom right).
2. Type a name. It becomes the folder name and the game's name in Godot.
3. Check the location. The default is:
   - on a computer: a `TesseraProjects` folder inside your Documents folder (use the folder icon to
     pick another place);
   - on Android and iOS: the app's private storage.
4. Check the game's resolution (640x360 by default) and pick how it is drawn:
   - **HD** (the default): drawn at the screen's resolution. The game keeps its own resolution for
     where things go, but pictures bigger than its pixels (a title logo, a painted background) stay
     sharp. Pixel art still looks like pixel art.
   - **Pixel**: drawn at the game's resolution and then stretched, every pixel the same size, like a
     classic console. Big pictures are reduced to the game's pixels.
   It is Godot's `display/window/stretch/mode` (`canvas_items` or `viewport`) and can be changed later
   in Godot's Project Settings.
5. If your Tessera build includes extra modules, pick a template. Otherwise the project starts from
   the basic RPG template.
6. Press **Create project**. Tessera creates the folder and opens the project.

## Inside a project

The editor shows your maps in the middle and a side panel with tools. The panel button at the top
right shows or hides the panel. On a phone the panel opens as a sheet from the bottom; tap the arrow
at its top (or use the back button) to close it. The back arrow at the top left returns to your
projects.

The map editor is being built; for now the editor screen is a preview.

## Phone or computer

Tessera works the same on both. Differences:

| | Phone or tablet | Computer |
|---|---|---|
| New project | round **+** button | **New project** button |
| Dialogs | fill the screen | float in the middle |
| Editor panel | sheet from the bottom | sidebar on the right |
| Back | system back button or gesture | back arrow, or Escape to close a dialog |
| Project folder | app storage | `Documents/TesseraProjects` |
| Exported zips | app storage (`exports`) | your Downloads folder; press **Show** to open it |

On a phone, export a zip to move a project to a computer.

## Settings

The sliders icon on the projects screen opens **Settings**:

- **Theme**: System (follows your device), Light or Dark.
- **Interface size**: Small, Default, Large or Larger. Makes all text and buttons bigger or smaller.

Settings are saved and applied right away.

## Open a project in the Godot editor

1. Install Godot 4.7 or newer (standard version) from godotengine.org.
2. Open Godot. In the Project Manager press **Import**, choose the project's folder (or the
   `project.godot` file inside it) and press **Import & Edit**.
3. If you received a zip, extract it first, then import the extracted folder.

The project already uses the Compatibility renderer, so it runs on desktop, mobile and web. Changes
you make in Godot show up in Tessera the next time you open the project, and the other way round.
Avoid having the same project open in both programs while saving.

## On a phone or tablet (Android)

Tessera keeps your projects in **Documents/TesseraProjects**, where your files app (or a computer
over USB) sees them, once you allow it to reach your files: the new project dialog shows **Allow
file access**, which opens Android's settings for "All files access". Then the folder button next to
the location lets you pick any folder. Without the permission, projects stay in Tessera's private
folder, which only Tessera can open. Tessera is meant for landscape.
