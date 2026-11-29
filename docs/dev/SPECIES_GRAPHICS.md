# Species graphics editor (app)

`app/modules/pokebw2/species_graphics/`, opened from the Pokémon module's editor tab
(`module.gd`: `editor_tabs`, `create_editor_panel`, `open_species_graphics`). App code only: none
of it goes into game projects.

| File | Role |
|---|---|
| `t_species_art.gd` (`TSpeciesArt`) | Paths of each graphic in a project (the same the game reads: `TSpeciesSheets`, `TBw2Followers.sheet_path`, the field move cut-in's `cry_stream`), what a slot shows now with the game's fallback order (`current`, `fallbacks`: variant, then normal, then the base species; project, then Tessera's template/module art), `prepare` (GIF, sheet or single PNG → sheet + B2W2 timeline JSON; icon and overworld strips), `save`, `remove`, `save_cry`, `timeline_conflict` (variants of a side share one JSON) |
| `t_gif_decoder.gd` (`TGifDecoder`) | GIF 87a/89a: palettes, transparency, interlacing, disposal; frames on the full canvas with delays in hundredths |
| `t_species_preview.gd` (`TSpeciesPreview`) | Draws a slot as the game plays it: `TSpeciesSheet` timeline for front/back (largest whole scale that fits), two icon frames every 12 ticks and the overworld walking in four directions, these two at their real size (`native_size`) |
| `t_species_graphics_screen.gd` (`TSpeciesGraphicsScreen`) | The screen: search list, form / sex / shiny, four cards and the cry; changes wait in `pending` until `save()` |
| `t_species_bulk.gd` (`TSpeciesBulk`) | Bulk import: `make_template` (a folder per form, README, `_example` copied from `example/`), `parse` (file name grammar), `scan`, `apply` / `Job` (forms in parallel on `WorkerThreadPool`, each form's files in order with normal variants first; the screen polls `Job.done()` / `progress()` for its progress bar; a `front.json` / `back.json` next to a PNG sheet is used through `TSpeciesArt.prepare_with_meta`) and its `Report` |
| `example/` | The bulk import example (`.gdignore`, raw files): built by `tools/pokebw2/make_bulk_example.py` from Tessera's own art, GIFs with an exact palette. An exported Tessera must include these raw files (export include filter) for `copy_example` |
| `TSpeciesArt.species_index(project_dir)` | The species and forms the editor lists and the bulk import makes folders for: read from the project's own battle dex (`addons/tessera_pokebw2/battle/showdown/dex_data/species/*.tres`, only the `[resource]` fields it needs), else Tessera's; species a game adds to its dex appear with their forms (`other_formes`, Gigantamax, and any species whose `base_species` is the base). Cached until the folder's file count changes |

- The species list shows each species' icon (first frame at 32 px), filled in a few per frame
  (`ICONS_PER_FRAME`) and refreshed after a save or an import.
- Icons, footprints and the Pokédex entries Tessera ships come from `tools/pokebw2/import_species_extras.py`
  (icons: pokebw2's `icon.png`, two stacked 32x32 frames, put in a row at 2x like Tessera's own; pokebw2's `res/pokemon/<species>/footprint.png`, 16x32 DS tiles whose palette index 4 is the
  print, rebuilt as 16x16 with the toe band (rows 16-23) over the heel band (rows 0-7); its
  `data.json` official entries in English and Spanish, height and weight; colour and shape names,
  and Spanish texts after Gen 5, from NoomEngine's `data/pokedex/entries.json`). Nothing in the
  game reads them yet: they are where the Pokédex will.
- Not added, with reasons: the still sprites (`front_single.png`, B2W2 uses them in menus Tessera
  draws with the animated sheet), the normal and shiny palettes (shiny sheets are separate images
  here), the Musical sprites (no Musical in Tessera) and the cry volume (no per-species volume in
  the audio yet).
- Speed: the species index is cached in `user://species_index_cache.json` (opening the editor
  again takes ~10 ms instead of ~500); previews redraw only when their frame changes and draw the
  checkerboard as one tiled texture; the GIF decoder paints raw RGBA bytes.
- GIF delays become 60 Hz ticks (`cs * 60 / 100`, at least 1; a delay of 0 or 1 is read as 10 cs,
  as browsers do). Sheets are packed in one row up to 12 frames, else a square-ish grid.
- A single PNG also gets a one-frame timeline, so a large still image is never cut into 160 px cells.
- Feet: in battle every frame of an animated sheet stands on the ground (its lowest drawn pixel).
  The front and back cards have a Height box that writes `"float"` into the side's timeline: sheet
  pixels off the ground, negative to sink it; the preview draws the ground line. A side the project
  does not have is copied from Tessera's art on save, since the timeline lives beside its sheet.
  `"feet_row"` (by hand in the JSON) fixes the feet at one row for an animation that hops.
- Saved PNGs have no `.import` yet: Godot imports them the next time the project opens.
- Tests: `tests/app/test_species_art.gd` (decoder, conversions, paths, save/remove, cry, index) and
  `tests/app/test_species_graphics_screen.gd` (the tab, search, forms, shiny, choosing, save,
  discard, remove). Capture: `tests/ui/scene_lib/capture_species_graphics.gd`.
