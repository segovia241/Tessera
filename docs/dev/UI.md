# UI library and app shell

The Tessera app (`app/`) is built only from the components and theme in `addons/tessera_ui/`. The
look comes from **one global Theme generated from a palette**; nodes pick a look through
`theme_type_variation`, never through `add_theme_*_override`.

## Files

| Path | Purpose |
|---|---|
| `addons/tessera_ui/t_tokens.gd` | `TTokens`: spacing, radii, font sizes and weights, touch targets, breakpoints, theme paths, every variation name (`VARIATIONS` maps each to its base type) |
| `addons/tessera_ui/t_palette.gd` | `TPalette`: colors; `TPalette.light()` and `TPalette.dark()` |
| `addons/tessera_ui/t_theme_builder.gd` | `TThemeBuilder`: palette + tokens -> `Theme` |
| `addons/tessera_ui/t_icons.gd` | `TIcons`: hand-written 24x24 stroke SVG icons, rendered at 2x and cached |
| `addons/tessera_ui/t_ui.gd` | `TUi`: control factories, overlay host lookup, theme loading, window scaling, `relative_time`, `pretty_path` |
| `addons/tessera_ui/theme/tessera_theme.tres`, `tessera_theme_dark.tres` | Generated themes. Never edit by hand |
| `addons/tessera_ui/fonts/` | Adwaita Sans (Inter-based variable font, SIL OFL 1.1, license in `OFL.txt`) |
| `addons/tessera_ui/components/` | Components: one `t_*.gd` script plus a `t_*.tscn` scene with that script |
| `tools/ui/build_theme.gd` | Regenerates both theme files |
| `tools/ui/capture.gd` | Renders every main screen to PNG for visual review |

## Tokens

- Spacing: `SPACE_XS 4`, `S 8`, `M 12`, `L 16`, `XL 24`, `XXL 32`, `XXXL 48`. Use only these.
- Radii: `RADIUS_S 8` (segments), `M 12` (buttons, fields), `L 16` (cards), `XL 24` (dialogs, sheets).
- Font sizes: caption 13, small 14, body 16, subtitle 18, title 24, display 32. Weights 420 / 560 / 680
  through `FontVariation` on the variable font.
- Touch: every interactive control is at least `TOUCH_MIN = 44` px tall (`TOUCH_COMFORT = 48` for
  list rows and the FAB). The builder computes vertical content margins from the real font height so
  this holds whatever the font; `tests/test_ui_theme.gd` measures it.
- Breakpoints by **the width of the control itself**, not the window: phone `< 600`, tablet `< 1024`,
  desktop otherwise (`TTokens.breakpoint_for_width`).

## Theme generation

```
godot --headless --path . -s res://tools/ui/build_theme.gd
```

Change a color in `TPalette`, a size in `TTokens` or a style in `TThemeBuilder`, then regenerate.
`tests/test_ui_theme.gd` fails if the saved theme no longer matches the palette.

The light theme is also `gui/theme/custom` in `project.godot`, so scenes preview with it in the Godot
editor. At runtime `TesseraApp` sets `theme` on its root control to the light or dark file; every
screen, dialog and toast lives under that control, so switching is one assignment.

Colors that components draw themselves (avatars, map grid, icon tints) are stored in the theme as
colors of the custom type `TColors` (`get_theme_color(&"accent", TTokens.COLORS_TYPE)`), and those
components redraw on `NOTIFICATION_THEME_CHANGED`.

### Variations

| Base | Variations |
|---|---|
| Button | `PrimaryButton`, `SecondaryButton`, `DangerButton`, `FlatButton`, `IconButton`, `FabButton`, `SegmentButton`, `ToastButton` |
| Label | `Display`, `Title`, `Subtitle`, `BodyStrong`, `SecondaryText`, `Caption`, `FieldLabel`, `ErrorText`, `AppBarTitle`, `CardTitle`, `DialogTitle`, `ToastText` |
| PanelContainer | `Background`, `Surface`, `Card`, `CardFlush`, `CardHover`, `CardPressed`, `ListItem(Hover/Pressed)`, `AppBar`, `Toolbar`, `Sidebar`, `BottomSheet`, `DialogPanel`, `SheetPanel`, `Scrim`, `ToastPanel`, `SegmentedBar`, `MapArea`, `IconBadge` |
| LineEdit | `LineEditError` |

Base types (Button, LineEdit, CheckBox, CheckButton, OptionButton, scroll bars, tabs, popups,
tooltips, sliders) are styled too, so plain Godot controls already match.

## Components

All are `class_name T*`, build their children in `_init` (so `T*.new()` and the `.tscn` behave the
same), never use `_process`, and report interaction through signals.

| Component | Base | Public API |
|---|---|---|
| `TIconButton` | Button | `icon_name`; `TIconButton.new(icon, tooltip)`; 44x44 |
| `TCard` | PanelContainer | `clickable`, `pressed`, `set_variations(normal, hover, pressed)`; taps ignore drags so cards scroll on touch |
| `TListItem` | TCard | `title`, `subtitle`, `icon_name`, `trailing`, `add_trailing(c)` |
| `TAvatar` | Control | `text`, `side`; initial on a color picked by hash |
| `TProjectCard` | TCard | `set_project(name, path, last_opened)`; `open_requested`, `export_requested`, `delete_requested` (path) |
| `TAppBar` | PanelContainer | `title`, `subtitle`, `show_back`, `show_logo`, `back_pressed`, `add_action(icon, tooltip) -> TIconButton`, `add_control(c)` |
| `TDialog` | Control | `title`, `dismissable`, `max_width`, `free_on_close`, `content`, `actions`, `initial_focus`, `add_action(text, variation, closes)`, `open(from)`, `close()`, `opened`, `closed`, `is_sheet` |
| `TConfirmDialog` | TDialog | `message`, `confirm_text`, `cancel_text`, `danger`, `confirmed`, `cancelled`, `TConfirmDialog.ask(from, title, message, confirm, danger)` |
| `TTextField` | VBoxContainer | `label_text`, `text`, `placeholder`, `helper_text`, `error`, `has_error()`, `add_trailing(c)`, `grab_field_focus()`, `text_changed`, `text_submitted` |
| `TToast` | PanelContainer | `TToast.show_message(from, text, kind, action_text, action, duration)`; kinds `KIND_INFO/SUCCESS/ERROR`; `dismiss()`, `action_pressed`, `dismissed` |
| `TSegmented` | PanelContainer | `options`, `selected`, `expand`, `buttons`, `selected_changed(index)`; also the compact tab bar |
| `TEmptyState` | VBoxContainer | `icon_name`, `title`, `message`, `action_text`, `action_pressed` |
| `TResponsiveContainer` | Container | row on wide, stacked under `stack_below`; `separation`, `is_stacked`, `current_breakpoint`, `breakpoint_changed`, `stacked_changed` |
| `TAdaptiveGrid` | Container | `min_column_width`, `max_columns`, `gap`, `columns`, `columns_changed` |
| `TContentColumn` | Container | centered column up to `max_width`, side padding 16/24/32 by breakpoint, `padding_top/bottom` |
| `TAdaptiveSplit` | Control | `main_area`, `side_content`, `side_width`, `sheet_fraction`, `side_open`, `toggle_side()`, `is_side_visible()`, `is_phone`, `side_toggled`, `breakpoint_changed`; sidebar on wide, bottom sheet on phone |

### Overlays

Dialogs and toasts are controls, not windows: they work the same on every platform, inherit the
theme and can be tested headless. `open(from)` / `show_message(from, ...)` walk up from `from` to the
nearest control in the group `TUi.OVERLAY_GROUP` (the app's `overlay` layer) and add themselves
there. `TDialog` closes with Escape when it is the topmost dialog; the app routes the Android back
button (`NOTIFICATION_WM_GO_BACK_REQUEST`, with `quit_on_go_back=false`) to the top dialog, then to
the screen's `handle_back()`, then pops the screen, then quits.

## Responsive rules

- Decide layout from the control's own width (`size.x`) on `resized` / `NOTIFICATION_RESIZED`, never
  from the window size, so components nest and test in any `SubViewport`.
- Phone (`< 600`): dialogs are full-screen sheets with full-width action buttons; the project list
  is one column with a floating "new" button; the editor side panel becomes a bottom sheet toggled
  from the app bar; settings rows stack the label above the control (`TResponsiveContainer`).
- Tablet and desktop: dialogs are centered cards up to 520 px; grids add columns of at least 340 px;
  pages are centered in a column up to 1120 px.
- Text that can overflow uses `OVERRUN_TRIM_ELLIPSIS` or autowrap with `custom_minimum_size.x = 1`.

## Scaling

`TUi.apply_window_scale(window, user_scale)` makes the root window show density-independent pixels:
it keeps `canvas_items` stretch with `expand` aspect and sets `content_scale_size` to the physical
size divided by `device_scale() * user_scale`. `device_scale()` is `dpi / 160` on Android (like `dp`)
and `DisplayServer.screen_get_scale()` elsewhere. It runs on start, on `size_changed` and when the
"Interface size" setting changes. Tests and the capture tool set `manage_window = false`.

## App shell

| Path | Purpose |
|---|---|
| `app/main.tscn`, `app/tessera_app.gd` | `TesseraApp`: services, theme and scale, screen stack (`push_screen`, `pop_screen`, `go_back`), overlay layer, `open_project`, `open_settings` |
| `app/screens/t_screen.gd` | `TScreen` base (`app`, `handle_back()`, `on_shown()`, `is_phone()`) |
| `app/screens/t_project_manager_screen.gd` | Project list, create, export, delete |
| `app/screens/t_create_project_dialog.gd` | Name, location (folder picker on desktop), template picker when modules add templates |
| `app/screens/t_editor_screen.gd`, `t_map_canvas.gd` | Placeholder editor: app bar, map area, side panel tabs (built-in plus module tabs) |
| `app/screens/t_settings_screen.gd` | Theme (system/light/dark) and interface size |
| `app/services/t_project_service.gd` | `TProjectService` (no UI) |
| `app/services/t_app_settings.gd` | `TAppSettings`: `user://settings.cfg`, section `ui`, keys `theme_mode`, `scale` |
| `app/modules/` | Module registry (below) |

### TProjectService

- `create_project(name, parent_dir, overlays = []) -> Dictionary` copies `base_sources`
  (`res://templates/game_base` -> project root, `res://addons/tessera_runtime` ->
  `addons/tessera_runtime`) and then each overlay `[res_dir, dest_rel]`, recursively, skipping
  `.godot`, `.import` and `.git`. Missing or empty sources are fine. Then it writes `config/name` into
  the project's `project.godot` (editing the line in place, or creating a minimal file). On failure it
  returns `{}` and sets `last_error` (a sentence for the user).
- Copies go through `DirAccess` + `FileAccess`, never OS commands, so they read from a `.pck`. In an
  exported build Godot converts and remaps resources (`.gd`, `.tscn`, images), so the original files
  are not in the pack. For that case `app/tools/build_bundles.gd` packs every source folder into
  `res://app/bundles/<path>.zip` (`godot --headless --path . -s res://app/tools/build_bundles.gd`
  before exporting), the export preset must add `app/bundles/*.zip` to its include filter, and the
  service extracts those zips when `prefer_bundles` is on (default: not running in the editor).
- Registry `user://projects.json`: `{"version": 1, "projects": [{name, path, last_opened}]}`.
  `list_projects()` (newest first, skips folders that disappeared), `register`, `touch`, `forget`,
  `find_project`.
- `delete_project(path)` only deletes folders that contain `project.godot`.
- `export_zip(project, zip)` writes the project under a top folder named after it, without `.godot`.
  `default_zip_path` uses Downloads on desktop and `user://exports` on mobile.
- `default_projects_dir()`: `Documents/TesseraProjects` on desktop, `user://projects` on Android/iOS.

### App modules

Modules are a build-time choice (see `docs/dev/MODULES.md`). `TModuleRegistry` lists the folders
under `res://app/modules/` that contain a `module.gd` extending `TAppModule`; a build without the
folder shows nothing of it, and there is no Settings switch. Nothing outside `app/modules/` names a
specific module. A module overrides:

- `id`, `display_name`, `description` (set in `_init`; defaults come from the folder name).
- `editor_tabs() -> Array[Dictionary]`: `{id, title, icon}`; appended to the editor side panel.
- `create_editor_panel(tab_id, project_path) -> Control`: the panel shown for one of its tabs.
- `project_templates() -> Array[Dictionary]`: `{id, name, description, overlays}`, where `overlays`
  is an array of `[res_dir, dest_rel]` copied over `game_base`. The create dialog shows a template
  picker only when at least one exists; without modules projects come from `game_base` only.
- `export_exclude_filters() -> PackedStringArray`: globs for exports that leave the module out.

`tests/fixtures/modules/sample/` is a minimal example used by the tests.

## Adding a component

1. Pick tokens and existing variations first. If a new look is needed, add its name to `TTokens`
   (and to `VARIATIONS`), style it in `TThemeBuilder`, regenerate the themes.
2. Write `addons/tessera_ui/components/t_<name>.gd` with `class_name T<Name>`: build children in
   `_init`, expose properties with setters, emit signals, no `_process`, react to size in
   `NOTIFICATION_RESIZED` and to theme changes in `NOTIFICATION_THEME_CHANGED`. Interactive parts must
   be at least `TOUCH_MIN` tall.
3. Add a `t_<name>.tscn` whose root has the script.
4. Cover it in `tests/test_ui_theme.gd` or `tests/test_app_smoke.gd`, and add it to the table above.

## Adding a screen

Extend `TScreen`, build the layout in `_init(p_app)` (call `super(p_app)` first), usually an
`TAppBar` above a `ScrollContainer` > `TContentColumn` > `VBoxContainer`. Open it with
`app.push_screen(TMyScreen.new(app))`. Add it to `tools/ui/capture.gd` and check both themes at
phone and desktop sizes.

## Visual review

```
godot --path . --rendering-driver opengl3 -s res://tools/ui/capture.gd
```

Needs a display (it refuses to run headless). It seeds sample projects in
`~/.cache/tessera_tests/capture`, renders every screen in light and dark at phone (360x800 at 2x) and
desktop (1280x720) sizes through `SubViewport`s, and writes PNGs to `~/.cache/tessera_tests/screens`.

## Tests

```
godot --headless --path . --import
tests/run.sh test_ui_theme test_project_service test_app_smoke
```

Temporary files go to `~/.cache/tessera_tests/` (never `/tmp`) and are removed at the end.
