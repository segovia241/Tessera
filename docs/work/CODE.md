# Writing code

## Every type is written down

Godot is never left to infer a type. The project treats an untyped or inferred declaration as an
error (`gdscript/warnings/untyped_declaration=2` and `inferred_declaration=2` in `project.godot`,
for the addons too; new game projects apply it to `addons/tessera_runtime`).

- Never `:=`. Write the type: `var count: int = 0`, `const STEP: float = 1.0 / 60.0`.
- Every parameter and every return: `func heal(pokemon: TPokemon, amount: int) -> bool:`; a function
  that returns nothing says `-> void`.
- Loop variables too: `for member: TPokemon in party.members:`, `for i: int in 6:`.
- Lambdas as well: `func(index: int) -> bool: return index > 0`.
- Typed collections where the content is known: `Array[TPokemon]`, `PackedStringArray`,
  `Dictionary[String, int]`.
- A value of unknown type (`Variant`, a parsed JSON, `get_node`) is cast before it is used:
  `load(path) as PackedScene`, `int(data.get("level", 1))`, `str(value)`.
- When the exact type of an expression is not clear, assign it to a variable of a type it cannot
  be: the parser's error names the real type.

## Zero warnings

The project has no GDScript warning and stays so. After touching scripts:

```
tests/mem_guard.sh
tools/check_script_warnings.sh tests/godot_slot.sh systemd-run --user --scope -q -p MemoryMax=1500M -p MemorySwapMax=0 -- timeout 500 godot
```

Its output must be empty. The usual causes:

- A parameter with the name of a member or a global: call it `p_name`.
- A local with the name of a member: give it its own name, and check the new name is not already
  used in that function.
- Integer division on purpose: `@warning_ignore_start("integer_division")` at the top of the file.
- A ternary whose two sides have different types: make both the same type.
- A signal emitted only from outside: `@warning_ignore("unused_signal")` on it.

## Writing

- Code, documentation and commit messages in English.
- No comments that narrate the code or a change. `##` documentation above a class, a function or
  an exported property says what it is for and, when it follows the original, where pokebw2 does it
  (the file and the function: `btlv_gauge.c`, `BattleClient_ScExpGain`) and how it differs.
- Developer documentation goes in `docs/dev/` (`docs/dev/pokebw2/` for the module), the one for
  game makers in `docs/user/`; it is updated in the same change as the code.
- Names of constants in `UPPER_CASE`, of classes with the area's prefix (`T` for the runtime,
  `TBw2` for the Pokémon module's own systems).

## Texts

- Every text the player or the app's user sees is a key in the CSV files (`keys,en,es`), never
  written in the code or the scene: `tr(&"BW2BAG_MSG_LEVEL_UP").format({...})`.
- A text that is no longer used is removed from the CSV with the code that used it.
- Names from the Pokédex data (species, moves, abilities, items) stay in English for now.

## Scenes and scripts

- What is seen is in the scene; the script only fills the nodes it is given through exported
  properties and skips the ones left empty (UI.md).
- A value a game may want to change (a time, a sound, a sprite sheet, a position) is an exported
  property of the script or of the scene, with pokebw2's value as the default, not a number lost in
  the code.
- Sounds and art come from pokebw2 through the tools in `tools/pokebw2/` (METHOD.md); pokeemerald's
  only when the owner chooses it (`tools/pokeemerald/`), La Base de Sky's only when the owner asks.

## Git

- Work on a branch made from `branch-alfa`; `branch-alfa` itself is never changed.
- Commit only when the owner asks, naming the files: changes of the owner in the working tree
  (`project.godot`, files the owner left) are not added. No push unless asked.
- `.gitignore` ignores `build/`, which also matches `tools/build/`: a new file there is added with
  `git add -f`.
- Test projects, captures and scratch scripts stay outside the repository, in
  `~/.cache/tessera_tests/`.
