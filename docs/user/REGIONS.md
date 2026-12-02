# Regions

Regions group your maps by the part of the world they are in. What depends on the region uses the
map the player is on: in a Pokémon project, which regional forms evolution gives.

## Making regions

Open the **Regions** module on the editor's left rail. A Pokémon project always has **Alola, Galar,
Hisui and Paldea** (with a lock): the regions of the regional evolutions, each giving its own forms.
They cannot be renamed, deleted or given other forms; you only choose their maps. **New region** makes
one of your own, which you can name, give any regional evolutions and delete.

Choose the maps in the tree:

- group them **By kind** (each house under its town, as in the map list), by **Groups** or by
  **Folders**;
- check a map, or a heading or a town to check everything under it;
- type in the filter and press **Check shown** / **Uncheck shown**.

A map is in one region only. A map already in another region shows its name with a lock and cannot
be checked: take it out of that region first.

Other ways:

- In the map list's **Regions** view, right click a map in no region to put it in one, or a map in a
  region to take it out. In the **Groups** view, right click a group: **Put the group in …** puts its
  maps that are in no region in a region.
- In a map's **Properties**, the **Region** field (in Place).

Everything is saved at once in your project's `data/regions.json`. If you export with your own
export preset, include `*.json` files.

## Pokémon: regional evolutions

A region's **Regional evolutions** says which regional forms evolve there:

| Regional evolutions | Pikachu + Thunder Stone | Exeggcute + Leaf Stone | Cubone Lv 28 at night | Koffing Lv 35 | Mime Jr. knowing Mimic |
|---|---|---|---|---|---|
| None (usual forms) | Raichu | Exeggutor | Marowak | Weezing | Mr. Mime |
| Alola | Raichu of Alola | Exeggutor of Alola | Marowak of Alola | Weezing | Mr. Mime |
| Galar | Raichu | Exeggutor | Marowak | Weezing of Galar | Mr. Mime of Galar |

A map in no region gives the usual forms. As in the games, Cubone becomes Marowak of Alola only at
night; by day it becomes the usual Marowak.
