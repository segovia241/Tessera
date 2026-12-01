# Regions

Regions group your maps by the part of the world they are in. What depends on the region uses the
map the player is on: in a Pokémon project, which regional forms evolution gives.

## Making regions

Open the **Regions** module on the editor's left rail.

1. **New region** makes one; type its name.
2. Put maps in it, several at once:
   - type in the filter (`route`) and press **Check shown** to put every map it keeps in the region
     (**Uncheck shown** takes them out);
   - **Add a map group** puts every map of one of your map groups in it;
   - or check maps one by one.
3. A map is in one region only: a map of another region shows that region's name, and checking it
   here moves it.

Other ways:

- In the map list choose the **Regions** view: right click a map to move it to a region.
- In the **Groups** view, right click a group: **Put the group in …** puts all its maps in a region.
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
