# Pokédex record, level cap, Nuzlocke and randomizer

Four systems of the Pokémon module (`addons/tessera_pokebw2/pokedex/`, `addons/tessera_pokebw2/challenge/`)
that a game can use on their own or together (a Randomlocke is the Nuzlocke mode with the randomizer).
Black 2 / White 2 have only the Pokédex; La Base de Sky has the Pokédex and Exp. Candies. The level cap,
the Nuzlocke mode and the randomizer exist in neither: they follow Bulbapedia's "Nuzlocke Challenge",
the Universal Pokémon Randomizer and the options Pokémon Uranium shows at New Game. Everything is
behind game flags (`docs/dev/FLAGS.md`), so a game turns any rule off and the debug menu shows them.

Test: `tests/run.sh test_challenge`.

## Pokédex record (`TBw2Pokedex`)

A save section `pokebw2.pokedex` (version 1), `TBw2Pokedex.shared()`, registered by
`pokedex/tessera_boot.gd`. It keeps, by base species id (`raichu` for Raichu of Alola):

- `seen`, `caught` (owned): La Base de Sky's `Player_Pokedex` `@seen`, `@owned`;
- `forms`: form id to bits (`SEEN_MALE`, `SEEN_FEMALE`, `SEEN_SHINY_MALE`, `SEEN_SHINY_FEMALE`), Sky's
  `@seen_forms`; a battle-only form (Mega, Primal, Gigantamax, or one with `changes_from`) is
  recorded as the form it changes from, as Sky's `register` does;
- `caught_counts`, `defeated_counts` (Sky's `@caught_counts`, `@defeated_counts`).

`summary()` gives `{seen, caught}` for the title's preview (`TBw2PokedexSavePreview`). `read` skips
values of the wrong type, so an old or damaged save loads.

Where it is filled, as Sky does:

| When | Call | Sky |
|---|---|---|
| A wild foe is sent out or changes form | `register_seen` (battle event `foe_seen`) | `pbSetSeen` in `pbSendOut`, form change |
| A wild foe faints | `register_defeated` (`foe_defeated`) | `pbRecordAndSetDefeated` |
| A capture | `register_caught` (owned, counted) | `pbRecordAndStoreCaughtPokemon` |
| `givemon`, an evolution, a fusion | `register_owned` | `pbAddPokemon`, `pbEvolutionSuccess` |

The capture reads it: `engine_context` gives `dex_caught` (Capture Power) and `caught_species`
(the Repeat Ball). Scripts: `setdexseen`, `setdexcaught`, `checkdexseen`, `checkdexcaught`,
`getdexseen`, `getdexcaught` (`docs/user/SCRIPTING_REFERENCE.md`). There is no Pokédex screen yet.

## Battle events (`TBw2BattleEvents`)

General signals of the wild battle (`TBw2BattleEvents.events()`), for any system to listen to:
`wild_started(battle)` (before the scene, `battle.context` may still be changed), `foe_seen`,
`foe_defeated`, `party_fainted(pokemon, battle)`, `battle_ended(battle, outcome)`. They come from
the presenter's `event_played` (`TBw2WildBattle._on_event`). Trainer battles run through the same
class and send them too; `wild_started` comes only before a wild one. Only the wild battle is tested.

## Level cap (`TBw2LevelCap`)

| Flag | Default | |
|---|---|---|
| `VAR_LEVEL_CAP` | 0 | The cap; 0 is none. Scripts: `setlevelcap N`, `clearlevelcap`, `getlevelcap [VAR]`. |
| `FLAG_LEVEL_CAPS` | on | Off, the game plays without a cap even when its scripts set one (the player's choice at New Game). |
| `VAR_LEVEL_CAP_EXP` | `EXP_NONE` | At the cap: no experience (`EXP_NONE`, the hard cap of most fangames), or up to one point short of the next level (`EXP_FILL`). |

What it stops:

- Battle experience and the Exp. Share: `TBw2WildSetup.member_data` sends each member's
  `exp_limit`, and `TBw2WildEngine._award` cuts the share there; a member that gets nothing has no
  "gained Exp. Points" line. Effort values are still gained.
- Rare Candy: refused at the cap with "X can't grow past Lv. N for now." (`BW2_LEVEL_CAP_ITEM_REFUSED`).
- Exp. Candies XS, S, M, L, XL (100, 800, 3000, 10000, 30000, La Base de Sky's amounts and prices;
  `items_newer.json`): the amount is cut at the cap, refused at it.
- Not stopped: `givemon`'s level (the script says it), the debug menu's level, a follower in a link
  or team battle (its experience is the partner's game's). There is no daycare yet: it will have to
  call `TBw2LevelCap.limit_gain`.

Black 2 / White 2 has no Exp. Candy icon, so the template has La Base de Sky's (the owner's choice),
copied by `tools/pokebw2/import_sky_item_icons.py` into `templates/pokebw2/assets/bw2/items/`: Sky's
pictures centred on a 48x48 canvas, not scaled, credited to La Base de Sky and the Essentials team.
B2W2's own item icons are 32x32, so these are larger in the bag.

## Nuzlocke (`TBw2Nuzlocke`, `TBw2NuzlockeBattle`, `TBw2ChallengeSection`)

The flags and their defaults are in `t_bw2_nuzlocke.gd`'s header. The save section
`pokebw2.challenge` keeps the capture zones visited, the zones used (`zone → {species, result,
shiny}`, results pending, caught, fled, defeated, lost), the graveyard (`species, nickname, level,
area, foe`), how many times the whole party fell (`wipes`) and whether the player dropped the rules
(`failed`). Its signals: `encounter_recorded(area, species, result)` and `pokemon_died(pokemon)`.

### Capture zones (`TBw2CaptureZones`)

A zone is a property the map maker sets, not the map nor its name:

- `TBw2MapProperties.capture_zone` (the editor's map properties, Pokémon group, "Capture zone"):
  the zone of the whole map. Maps with the same id are one zone (a town and its houses). Empty: the
  map's place name, as before.
- `TBw2MapProperties.capture_zone_areas`: `{"zone": id, "cells": Rect2i}` entries that make parts
  of a map zones of their own, so one map can hold four zones. The first area that holds the
  player's cell counts. They are painted in the app's map editor, tab Capture zones
  (`docs/dev/MAP_EDITOR.md`), or edited in Godot's inspector.
- `res://data/capture_zones.json` (the project's): `{"zones": [{"id", "name"}]}`, the zones in
  order with their shown names (a text or a translation key); the Pokémon template ships one with
  its seven places. A zone met that it does not list is
  added after them, shown by its id translated.

A zone is marked visited on entering a map (`TMapTravel.events().map_entered`) and at each step of
the player on a map with areas (`TWorld.step_finished`). `status(zone)` is not visited, pending
(visited, no encounter decided), caught or failed (the first encounter was defeated, fled or lost).
The screen that lists them is `TBw2ZonesScreen` (screen id `capture_zones`,
`addons/tessera_pokebw2/screens/capture_zones/`), with Kuronia's design
(`addons/tessera_kuronia/screens/zones/kuronia_zones_screen.tscn`, row `kuronia_zone_row.tscn` with
`TBw2ZoneRow`: one look per state, each a group of nodes in the row's scene). It is reached from the pause
menu, never as a row of its list (the owner's choice, 2026-12-06: it only exists in a locke): the
`TStartMenu` entry `capture_zones` has `listed` false and is visible while the Nuzlocke is on and
the game has a scene for the id (`TBw2CaptureZones.menu_visible`). Kuronia's menu opens it with L
(`shortcuts`: `page_previous`) and with a touch button at the bottom left
(`ShortcutButtons/ZonesButton`, in `shortcut_buttons`, icon `art/start_menu/capture_zones_button.png`
drawn with PixelMath, 24x24, its key written in the button by `shortcut_button_keys`); the button
hides without the Nuzlocke and L does nothing then. The template's B2W2 pause menu has the same: L
and a pill "Zonas" with its key in the bottom band, between the description and Back
(`Stage/Info/Zones`, text `BW2_ZONES_SHORT`). Up and down
scroll the zones, B closes. By touch (the pad is hidden there, as on every screen) a finger dragged
on the rows scrolls them a row for every row's height it travels (`drag_step`, 0 takes the row's
height plus the gap), the list following the finger; the mouse wheel scrolls a row; Volver is a button with its key
(`back_button`, Kuronia's action button). Kuronia's scene plays the Options screen's sounds: `select1` when
the list scrolls (`move_sound`, on the UI bus through `TAudio.play_ui`) and `cancel1` on closing
(`close_sound`). Test: `tests/pokebw2/test_challenge.gd` (`_test_zones_touch`).

### The rules

- First encounter: on `wild_started` `TBw2Nuzlocke.judge` decides for the zone where the player
  stands (`area_of` = `TBw2CaptureZones.zone_here`); a battle may give its own in
  `context["nuzlocke_area"]`. A free zone is recorded pending, and the battle's end sets the result.
  In a used zone the Ball is refused before it is thrown ("You already had your encounter in this
  zone!"), and none is spent.
- Dupes: a foe already owned does not use the zone and cannot be caught. With
  `FLAG_NUZLOCKE_DUPES_FAMILY` (on) the whole evolution line counts (walked back through `prevo`);
  off, only the species itself.
- Shiny: a shiny may always be caught and does not use the zone.
- Nicknames: after a capture "Give a nickname to the caught X!" and the name entry, without the
  yes/no.
- Set style: `TBw2Options.battle_style()` gives Set. Nothing reads the battle style yet (there is no
  "Will you switch?" question), so it has no effect until there is.
- Permadeath: a party Pokémon that faints in battle is marked `TPokemon.dead` (saved) for good and
  written in the graveyard once. By default it can still be revived, healed and used; the mark stays
  and the party shows it (below). With `FLAG_NUZLOCKE_NO_REVIVE` (off by default) it stays fainted:
  `heal()` (the Pokémon Center, the blackout) leaves it at 0 HP and Revives and Rare Candies are
  refused (`TPokemon.stays_fainted`, set by the Nuzlocke). After the battle it stays, goes to the PC
  or is released (`VAR_NUZLOCKE_DEAD`).
- Whole party fallen (with the mode on): "Every Pokémon of X has fallen..." and "Keep playing with
  the Nuzlocke rules?" (yes/no; `keep_rules_answer` without a player). Yes: "The Nuzlocke goes on!"
  and the usual blackout; under the strict switch the dead of the party get up this once, or the run
  could not go on. No: "The Nuzlocke rules are off.", the mode is turned off, `failed` is set, then
  the blackout. The randomizer is never touched, so a Randomlocke goes on randomized. There is no
  return to the title. This comes before a battle's `can_lose`.

Power Clear Bold's space had a flat outline (three points on one line, no area) that Godot drew as
a dot under every space of a bold label; `tools/fonts/clear_glyph.py` drops such contours (the font
file changed, the advance kept). `--scan` lists them: of the five power_* fonts only Power Green had
more, a one-point contour in `OE` (Œ) and in `uni2779` (❹) besides their outline, removed as well
(they drew nothing visible). Power Green's `uni25B3` (△) adds up to no area but is not flat: it
was left.

### The mark of the dead

`addons/tessera_kuronia/art/start_menu/dead_mark.png`, 8x8 like the party's shiny mark
(`shiny_mark.png`), drawn with PixelMath in Kuronia's palette (a skull: White, Silver, Ink). Shown
by `TPartyPlate.dead_mark` (node `Content/Dead` of `kuronia_party_plate.tscn`, beside the shiny mark,
at 44,26), so in the pause menu and the party screen. `TSummaryHeader.dead_icon` exists for the
summary, but no summary scene has the node yet; the battle's HP box shows no shiny icon, so it has
no dead mark either.

The level cap's switch is the general one above, shown on the same New Game screen.

## The New Game rules screen (`TBw2ChallengeScreen`)

`addons/tessera_pokebw2/screens/challenge/t_bw2_challenge_screen.gd`, with Kuronia's design
(`addons/tessera_kuronia/screens/challenge/kuronia_challenge_screen.tscn`, row
`kuronia_challenge_row.tscn` with `TBw2ChallengeRow`, tab `kuronia_challenge_tab.tscn` with
`TBw2ChallengeTab`). Everything seen is a node of those scenes: a row has one value label per kind
(on, off, any other value) and a tab one look when it is current and one when it is not, so a
designer restyles them in Godot; the script only fills the texts and shows the right look. One tab per flag section (Nuzlocke,
Randomizer, Level cap), one row per flag (the level cap's value and the seed are hidden:
`hidden_flags`), the rule's text and a summary of every tab ("Nuzlocke: 7 of 8 rules on."). Up and
down move, left and right change tab, A changes the value (a number goes through its `presets`;
the randomizer's Pokédex limit 0 shows "All"), B goes back to the title, Start begins the game: the
screen `next_screen` (`bw2_intro`). A Kuronia project opens it from New Game: its template sets
`tessera/game/start` to the screen id `challenge` (after `TSave.new_game`, so the values chosen are
the new save's).

Modes (2026-12-06, the owner's request): with `modes` (`TBw2ChallengeMode` resources: `id`,
`title_key`, `description_key`, `sections`, `flags_on`, `flags_off`) the screen opens on a first
step, `mode_step` (Kuronia: `kuronia_challenge_modes.tscn`, one `kuronia_challenge_mode_card.tscn`
per mode, `TBw2ChallengeModeCard`: title labels, text, a look selected and one not, a touch
`button`). Kuronia's three, sub-resources of the screen scene:

| Mode | Turns on | Turns off | Tabs |
|---|---|---|---|
| Normal | | `FLAG_NUZLOCKE`, `FLAG_RANDOMIZER`, `FLAG_LEVEL_CAPS` | none: straight to the question |
| Nuzlocke | `FLAG_NUZLOCKE`, `FLAG_LEVEL_CAPS` (shown) | `FLAG_RANDOMIZER` | Nuzlocke, Level cap |
| Randomlocke | `FLAG_NUZLOCKE`, `FLAG_RANDOMIZER`, `FLAG_LEVEL_CAPS` (shown) | | Nuzlocke, Randomizer, Level cap |

`shown_flags_on` turns a switch on and still lists it as a rule (the level caps, which Normal turns
off). One list (2026-12-06, the owner's request): with `heading_scene` (Kuronia:
`kuronia_challenge_heading.tscn`, `TBw2ChallengeHeading`) the sections are not tabs but one list in
`rows_scroll`, each under its heading; left and right do nothing, the list scrolls to the cursor.

A switch the mode sets is not a row (the Nuzlocke tab shows its 9 clauses, not the switch); the
summary still reads it. Up, down, left and right move between cards, A or Start choose, B goes back
to the title. After choosing, `rules_parts` show and B goes back to the modes. Start opens
`confirm` (`TBw2ChallengeConfirm`, Kuronia's `kuronia_challenge_confirm.tscn`: the mode's name, the
summary, Begin and Back, the cursor on Begin); A or Start on Begin starts the game, B or Back
returns to the rules. Without `modes` the screen opens on the rules of `sections` as before, and
without `confirm` Start begins at once.

Mouse and touch (2026-12-06, the owner's request): a mouse moving over a card, a row or an answer of
the dialog selects it (`TBw2Pointer.is_hover`: a real mouse, not the one Godot makes from a touch) and
a click chooses it; a finger's first tap selects and the second chooses (a card its mode, a row its
next value, an answer). The bottom bar of key hints is gone: the actions are buttons
(`kuronia/screens/common/kuronia_action_button.tscn`: its text and its key, as the pause menu's
shortcuts) in `Actions`: `change_button` does A (choose or change, `change_label` reads which),
`back_button` B, `begin_button` Start (shown only on the rules). The capture zones' Volver is the same
button.

Sounds (UI bus, Kuronia sets the Options screen's): `move_sound` (`select1`: cursor, tab, card,
answer), `change_sound` (`decide1`: a value), `choose_sound` (`decide1`: a mode, Begin),
`cancel_sound` (`cancel1`: B back, Back), `confirm_sound` (`open1`: the question opens); `music`
the title's (`title.ogg`), so the title's music goes on until the opening plays its own.

## Randomizer (`TBw2Randomizer`)

The flags and their defaults are in `t_bw2_randomizer.gd`'s header. Where it is applied:

| What | Where | Choice keyed by |
|---|---|---|
| Wild Pokémon (grass, water, overworld) | `TBw2WildPokemon.make` (`wild_here`) | seed, the area (as the Nuzlocke's), the species |
| Static (`setwildbattle`) | `TBw2FieldEvents.do_wild_battle` (`gift`) | seed, `static|` map |
| Given (`givemon`) | `TBw2PartyScript` (`gift`) | seed, `gift|` map |
| Trainers' teams | `TBw2Trainers._start` (`trainer_team`) | seed, the trainer's key, the slot |
| Items found (`finditem`) | `TItemScript.found_item_filter` | seed, map and event |
| Abilities | the Pokémon made above, and `TBw2Evolution.evolve` (keeps the slot) | seed, the species, the slot |

Levels, held items, IVs, EVs, the trainer and shininess stay; moves are the new species' own at that
level. The pool is every standard species of the battle Dex (the owner asked for the whole Pokédex,
not Black 2 / White 2's 649), up to `VAR_RANDOMIZER_MAX_DEX` when it is not 0, base forms only;
legendaries only for legendaries. A species without battle graphics in the project is drawn by
`TBattleSpriteProvider`'s fallback, Black 2 / White 2's "?" Pokémon (pokebw2's `res/pokemon/none`,
front, back and menu icon, imported by `tools/pokebw2/import_unknown_species.py` into
`addons/tessera_pokebw2/art/bw2/pokemon/unknown/`); the template has battle sheets for 53 species,
so most randomized Pokémon show the "?" until their sprites are imported. Similar strength: base stat total within 10 %, widened by 5 % until there are six.

## Not done

- The dead mark in the summary and in battle.
- A Pokédex screen; the "caught" mark in the battle's HP box.
- A switch prompt for the set style; the daycare; a graveyard screen.
