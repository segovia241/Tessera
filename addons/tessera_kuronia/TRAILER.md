# Kuronia trailer: what is still to integrate

Agreed with the owner on 2026-12-06. The trailer shows systems, not story: there are no overworlds
of new protagonists or characters yet. The owner records the trailer from scenes made for it; the
editing is theirs.

Sources from 2026-12-06 (owner): missing logic comes from La Base de Sky
(`~/Documents/GitHub/LA BASE DE SKY`), graphic resources from Black 2 / White 2
(`~/Documents/GitHub/pokebw2`).

## A. World and maps
1. Tile sheets: `Kuronia Resources/LastTilesets.png` (16 px tiles) split into several sheets by
   theme, with no tile repeated across them.
2. Trailer maps: tall grass meadow or forest, coast or lake, cave or volcano, a town with windows
   for the night, the snowy summit (exists).
3. Night lights in those maps (`TesseraLight`, `TesseraWindowLight` exist).
4. Seasons that change the tiles (`TBw2MapProperties.season_textures` exists, unused) and the
   season script commands (stubs today).

## B. Battle
5. Move animations: two or more for each mechanic's Pokémon (Mega, Primal Groudon and Kyogre,
   Mega Rayquaza, Dynamax, Z, Tera), Max Moves and Z-Moves included (none / only Inferno Overdrive
   today).
6. Dynamax HUD: a red HP box with a long bar.
7. Dynamax raid: the giant Pokémon with several HP bars, cooperative over multiplayer.
8. Weather that stays on screen in battle; terrains.
9. Gigantamax sprites for more species (6 today), if shown.

## C. Field
10. Field moves without learning them (Sky: `USE_HM_WITHOUT_LEARNING_THEM`): Cut, Strength, Rock
    Smash, Waterfall, Dive, Flash, Fly, Headbutt and their obstacles; Surf moved to the same rule.
11. Visible Pokémon extras: mass outbreaks, giant alphas (optional).

## D. Pokédex and DexNav
12. Pokédex: seen and caught, saved, and its screen.
13. DexNav: search level per species, revealed data, a hidden Pokémon to sneak up on, chains.

## E. Challenge modes
14. Nuzlocke: chosen at New Game with its clauses; fainted means dead; first encounter per area;
    a used-area mark. A level cap rule: the game sets the cap at any moment through a function
    callable from PKS scripts; it limits experience, Rare Candies and every other way of levelling.
15. Randomlocke: a randomizer with a seed per save (wild, trainers, items, abilities), balanced by
    strength.

## F. Interfaces and multiplayer
16. Screens that do not exist: Pokédex, DexNav, region map, trainer card.
17. Template screens to restyle for Kuronia: summary, options, mart, multiplayer (bag and PC
    boxes done).
18. Full multiplayer: the new rooms screen, trades, quick emotes or chat, battle rules.

## Trailer scenes
Every block leaves scenes the owner can start, play and record (`TesseraTestKit/trailer/`).
