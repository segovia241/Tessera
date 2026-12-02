# Credits

The people (or groups) whose work a project uses, and what is used of each. Generic (`rpg`).

## The file

`res://data/credits.json`, read and written by `TCredits` (`addons/tessera_runtime/core/t_credits.gd`):

```json
{"people": [
  {"name": "Pokémon Showdown", "uses": ["Battle simulator", "Pokédex, moves and abilities data"]},
  {"name": "nextsprites", "uses": ["Battle sprites of Raichu of Alola"]}
]}
```

A person is a name and a list of strings, in the order the editor leaves them. In the game
`TCredits.load_file` reads the file once and `people()` gives the list, for a credits screen (none
yet). An exported game needs `*.json` in its export preset's include filter, as `data/regions.json`.

## The editor

The Credits module on the rail, after Regions (`TCreditsPanel`, `app/screens/t_credits_panel.gd`):

- Left: the people with how many things each has, a search by name or by what is used, New person.
- Right: the chosen person's name and Delete person; the list of what the game uses of theirs, one
  field per line, with Add, move up, move down and remove.
- Every change is written at once.

Test: `tests/app/test_credits_panel.gd`.
