# Items and the bag

What the player carries: items in pockets, money, and the bag screen to look at them, use them,
give them to a Pokémon, toss them and register them. Developer details: `docs/dev/INVENTORY.md`.

## Opening the bag

- On the map: X opens the in-game menu, then Bag.
- In the bag: up and down pick an item, left and right (or a tab, or the arrows) change pocket,
  A opens the item's menu, B closes. Everything works by click or tap too.
- The item's menu: **Use** (items that do something on the map; if it cannot be used here the
  bag says "There's a time and place for everything! But not now."), **Give** (choose a Pokémon to
  hold it; if it already holds one you are asked whether to switch them), **Toss** (asks how
  many: up and down one, left and right ten, then asks to confirm), **Register** / **Deselect**
  (key items for quick use), **Cancel**.

## Items

In a Pokémon project every Black 2 / White 2 item exists already, with its English name,
description, pocket, price and icon. The pockets are Items, Medicine, TMs & HMs, Berries and Key
Items. Medicine (Potions, status heals, Revives) works from the bag; other field items (Repel,
Escape Rope, Bicycle...) are listed but say they cannot be used yet.

Your own item: create a `TItem` resource (`.tres`) and register it, or put several in a folder
and call `TItems.register_folder("res://items")` from a boot script. Fill `id` (lowercase, what
scripts use), `name`, `description`, `pocket`, `price`, `icon`, and the flags (key item,
countable, consumable, holdable, registrable).

## Scripts

```
giveitem ITEM_POTION 3      # gives and says "PLAYER obtained 3 Potions!"
finditem ITEM_ORAN_BERRY     # on an item ball: gives, says it and removes the ball
additem ITEM_REPEL           # gives silently; RESULT is 1 when it fitted
removeitem ITEM_POTION 2
checkitem ITEM_BICYCLE       # RESULT 1 when the bag has it
checkitemspace ITEM_POTION 5
bufferitemname STR_VAR_1 ITEM_POTION
addmoney 500
removemoney 200
checkmoney 1000
```

The bag and the money are saved with the game.

## The look

- The bag's picture changes with the pocket. Pokémon projects have a boy's (blue) and a girl's
  (pink) bag: set the game variable `player_gender` to 1 for the girl's (`setvar player_gender 1`),
  or set **Look** on the bag scene's root to First or Second to always use one.
- The screen is a scene in your project (`res://screens/bag/`): move, restyle or replace any
  node in the Godot editor. The rows, tabs and menu buttons are their own small scenes in the same
  folder.
- Opening the bag from your own code to pick an item:
  `var screen: TGameScreen = TGameScreens.open(get_tree(), &"bag", {"mode": "choose"})`, then
  `var item_id: Variant = await screen.closed` (null when cancelled). `"pockets": ["berries"]`
  shows only some pockets.

## Credits

The bag pictures are from "Bags, ripped by Ploaj, no credit needed". Item icons are extracted from
Black 2 / White 2.
