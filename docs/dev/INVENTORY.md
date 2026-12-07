# Inventory and bag

Items, pockets, the bag the player carries, money, what using or giving an item does, and the bag
screen. Code: `addons/tessera_runtime/inventory/`, `addons/tessera_runtime/screens/bag/` (the
`rpg` runtime), `addons/tessera_pokebw2/items/` and `addons/tessera_pokebw2/screens/bag/` (the
Black 2 / White 2 items and look). Tests: `tests/core/test_inventory.gd`, `tests/ui/test_bag.gd`,
`tests/pokebw2/test_items.gd`. Captures: `tests/ui/scene_lib/capture_bag.gd`. Guide for game
makers: `docs/user/INVENTORY.md`. The in-game menu that opens the bag: `START_MENU.md`.

## Model (`inventory/`)

| Class | Role |
|---|---|
| `TItem` (Resource) | One kind of item: `id`, `name`, `plural_name`, `description` (translation keys or text), `pocket`, `price`, `sell_price`, `icon` / `icon_path`, `sort_order`; flags `key_item`, `countable`, `consumable`, `holdable`, `registrable`, `tags`; `field_effect` and `effect_params`. `display_name(quantity)`, `display_description()`, `get_icon()`, `can_toss()`, `can_hold()`, `has_field_use()` |
| `TItemPocket` (Resource) | A pocket: `id`, `title_key`, `order`, `icon`, `slot_limit`, `stack_limit` |
| `TItems` (static) | Registry: `register`, `register_folder`, `add_source(resolver, lister)` for items made on demand, `item(id)`, `find(argument)` (`ITEM_POTION`, `Potion`, `potion`), `ids()`, pockets (`register_pocket`, `pockets()`, `pocket_ids()`, `pocket_of(id)`). Built-in pockets `items` (10) and `key_items` (50) |
| `TBag` | What the player carries: lists by pocket, quantities, `registered`, `money`, `last_pocket` and a cursor per pocket. `add` / `remove` are all or nothing; `room_for`, `has_room`, `move`, `sort(NAME / TYPE / QUANTITY)`, `set_registered`, `add_money`, `spend`; `to_data` / `from_data`. Signals `changed`, `money_changed`. `TBag.current()` is the game's |
| `TBagSection` | Save section `tessera.bag` (version 1); summary `{money, items}`. The bag object is never replaced, so references stay valid |
| `TItemUse` (static) | Field effects by name: `register(effect, handler)`, `can_use(item)`, `use(screen, item)`. Give: `set_give_handler(handler)`, `has_give_handler()`, `can_give(item)` (holdable and a handler), `give(screen, item)`. Handlers are `func(screen: TGameScreen, item: TItem) -> bool`, may await, and are named static functions |
| `TItemScript` | Script commands `giveitem`, `finditem`, `additem`, `removeitem`, `checkitem`, `checkitemspace`, `bufferitemname`, `addmoney`, `removemoney`, `checkmoney` on `TBag.current()` |

A handler returns true when the item was used (or given); the bag screen then takes one away (for
use, only when the item is `consumable`). The handler itself never removes the item.

## The bag screen (`screens/bag/`)

`TBagScreen` (extends `TCursorScreen`), screen id `bag`, start menu entry `bag` at order 30
(`BAG_TITLE`), both registered by `screens/bag/tessera_boot.gd`.

`args`:

| Key | Meaning |
|---|---|
| `mode` | `field` (default), `give` or `choose` |
| `pokemon` | Passed by the party's Give; the bag does not read it |
| `prompt` | Translation key shown in choose mode (default `BAG_PROMPT_CHOOSE`) |
| `pockets` | Ids of the pockets to show (default all, by `order`) |
| `pocket` | Pocket to open on (default the last one used, `TBag.last_pocket`) |
| `bag` | Another `TBag` than `TBag.current()` (tests, a storage box) |

- Up and down pick an item (the place is remembered per pocket), left and right change pocket,
  so do the tabs and the arrow buttons. Interact on an item: in `field` mode the item's menu,
  in `give` mode the item leaves the bag and the screen closes with its id (a key item or one
  that cannot be held says so and stays), in `choose` mode the screen closes with its id and the
  item stays. Cancel or Menu close with null.
- The item's menu (`actions_for(item)`): Use when the item has a `field_effect` (without a
  handler for it, `BAG_MSG_CANNOT_USE`: "There's a time and place for everything! But not
  now."), Give when `TItemUse.can_give`, Toss when it is not a key item, Register / Deselect when
  it is `registrable`, Cancel. Toss asks how many when there is more than one (up and down one,
  left and right ten, buttons for the pointer), then asks Yes or No with the message box.
- States: `ITEMS`, `ACTIONS`, `QUANTITY`, `BUSY` (a message or another screen is on top; every
  action is swallowed). The cursor list of `TCursorScreen` holds the item rows or the menu
  entries, by state.
- Signals `item_used`, `item_given`, `item_tossed(id, count)`, `item_registered(id, on)`.

Exported nodes and parts (every one optional): `pocket_tabs` (container) or `pocket_slots`
(nodes placed by hand) with `pocket_tab_scene`, `pocket_label`, `bag_picture`,
`previous_pocket_button`, `next_pocket_button`, `rows` with `item_row_scene`, `empty_label`,
`item_icon`, `item_name_label`, `description_label`, `money_label`, `prompt_label`,
`close_button`, `action_panel`, `action_list` with `action_button_scene`, `quantity_panel`,
`quantity_label`, `quantity_less`, `quantity_more`, `quantity_ok`, and the text keys of every
message.

| Part | Script | Exported nodes |
|---|---|---|
| `bag_item_row.tscn` | `TBagItemRow` | `button`, `icon_rect`, `name_label`, `count_label` (`count_key`, `BAG_COUNT` = "×{count}"), `registered_mark`, `selected_frame`, `normal_frame`, `more_name_labels`, `more_count_labels` |
| `bag_pocket_tab.tscn` | `TBagPocketTab` | `button`, `title_label`, `icon_rect` (`TItemPocket.icon`), `picture`, `current_frame` |
| `bag_action_button.tscn` | `TBagActionButton` | `button`, `title_label`, `selected_frame`, `normal_frame`, `more_title_labels` |

A row or entry with a `selected_frame` shows the selection itself; without one the screen's
`cursor` is placed over it. A `normal_frame` is shown while the row or entry is not selected, so a
design can give each look its own texts (a light row with dark text, a dark selected pill with white
text): every label in `more_name_labels`, `more_count_labels` and `more_title_labels` is filled as
the main one.

Optional nodes of `TBagScreen` for a list longer than its view and for menus beside the item:
`more_above` and `more_below` show while `scroll` can go up or down; `beside_row_panels` (the item's
menu, the toss count) are moved, when they open, so their top is the selected row's top plus
`beside_row_offset`, kept between the two y of `beside_row_limits`. Kuronia's bag uses both.

Sounds (UI bus): `move_sound` when the cursor, the pocket (left, right, a tab or an arrow touched) or
the toss count changes, `choose_sound` when an item, an entry of its menu or the count is chosen (A,
a click or a tap), `cancel_sound` when the item's menu or the count is left (B, its Cancel entry, the
close button), the screen's `close_sound` when the bag closes. Kuronia's bag and its party
(`kuronia_bag_party.tscn`) have the Options screen's: `select1`, `decide1`, `cancel1`.

### Bag pictures: `TBagArt`

A resource with three dictionaries from pocket id to texture: `normal`, `hovered` (pointer over
the tab), `open` (the pocket shown). The screen has `art` and `second_art`, and `look`:
`FROM_STATE` (default) uses `second_art` when the game state variable `look_var`
(`player_gender`) is 1, `FIRST` and `SECOND` force one. Tabs show `picture(pocket, is_current,
is_hovered)`; `bag_picture` shows the open picture of the current pocket, else the pocket's icon.
Nothing sets `player_gender` yet: the gender selection screen or a script should
(`setvar player_gender 1`).

## The module (`tessera_pokebw2`)

- `items/`: `TBw2Items` adds the pockets `medicine` (20), `tms_hms` (30), `berries` (40) and a
  source that makes items on demand from `items/data/items.json` and the battle dex; icons are
  looked up in `res://assets/bw2/items` and `res://templates/pokebw2/assets/bw2/items` (game
  content, not addon art). `TBw2ItemEffects`: the medicine handler (HP, status, revive, each with pokeemerald's `SE_USE_ITEM` as it takes effect (`audio/se/emerald/use_item.ogg`, tools/pokeemerald/render_se_use_item.py; the owner's choice over B2W2's `SEQ_SE_RECOVERY`), and a Rare Candy's level, which gives a fainted Pokémon the HP its maximum rose by (`status_rcv.c`): the level and the stats, "X grew to Lv. N!" with `SEQ_ME_LVUP` over the held music and no recovery sound, the stats window `TBw2LevelUpWindow`, the level's moves through `TBw2MoveLearning` and the evolution it has reached, as `plist_item.c` and `plist_sys.c`; the party screen
  opens in choose mode with `on_choose` and stays open while the medicine works: the HP bar fills on
  the plate (`TPartyPlate.animate_hp`), the message says what happened, and while the bag has more
  of the item another Pokémon can be picked; after the last one it closes (without B2W2's "used the last" line, which the owner took out),
  as B2W2's `PokeList_MessageDoneItem` and Essentials' `pbUseItem`; the item leaves the bag one per
  use, in `use_on`) and the give handler `give_to_pokemon`: asks for
  a Pokémon ("Give to which Pokémon?"), refuses an egg, gives the item, or when the Pokémon holds
  one asks to switch them and puts the old one in the bag. `TPartyItems.store` puts an item taken
  from a Pokémon back in the bag.
- After the party chooser closes, both handlers wait one frame before showing a message:
  `TGameScreens.close` keeps closing while the stack is longer than the index of the screen
  being closed, so a screen opened by code that resumes on `closed` was closed in the same loop
  and the message never showed (and the medicine messages never did before this change).
- `screens/bag/`: `bw2_bag_screen.tscn` and its parts, the same scripts on a Black 2 / White 2
  design, registered for `bag` by the module's boot script. `bw2_bag_boy.tres` (the first look)
  and `bw2_bag_girl.tres` are its `TBagArt`.

### B2W2 layout

A `Stage` of 320x180 drawn at 2x; labels inside it have scale 0.5 and Power Clear at 26.

- Title bar (`options/title_bar.png`): the pocket name, the prompt of the give and choose modes
  in cyan, the money.
- Left: the picture of the current pocket, open, at 2x; the arrows; below, one tab per pocket
  showing the pocket's picture at 1x (one texel per screen pixel) and a cyan mark under the
  current one.
- Right: four rows of the options row (`row.png`, `row_selected.png` for the selected one) as
  nine-patches: the icon at 1x and the name on the lighter tab, the quantity on the dark part, the
  held-item mark of the party for a registered item.
- Bottom: the party's bar with the icon at 2x, the description (three lines) and the party's
  back button.
- The item's menu is a column of the party menu buttons above the bottom bar; the quantity is
  one of those buttons with `<` and `>`.

### Differences from Black 2 / White 2 and NoomEngine

- B2W2 shows the pockets as a ring of pictures on the touch screen and the description on the
  top screen; here everything is on one 640x360 screen. The ring became a row of tabs plus the
  big picture.
- B2W2's Free Space pocket is not there; its pictures (`free_space_*.png`) are cut and in both
  `TBagArt` resources in case a game adds a pocket with id `free_space`.
- NoomEngine's bag (`scenes/ui/bag/bag_screen.tscn`) draws its look in code with eight
  Essentials pockets and a separate "choose pocket" state; here the pockets are the module's
  five, left and right change pocket from the list, and the look is the scene.
- Not ported from NoomEngine: favourites, sorting from the screen (`TBag.sort` exists), mail
  reading, battle mode (pockets for battle, Poké Balls), TM teaching, fishing rods and other
  field items (`bw2_field_<n>` effects have no handler, so the bag says they cannot be used).

## Tests

`tests/run.sh test_inventory test_bag test_items`.

- `test_bag`: the runtime's plain scene with test items: boot, pad and click in field mode (Use,
  "cannot use", Give through a test handler, Toss with a quantity, Register and Deselect, cancel),
  give and choose modes by pad and click, the bag picture by game state and by `look`.
- `test_items`: the module's scenes: the B2W2 in-game menu opened with X on a map and the bag
  from it, Give from the party menu and Take back, Give from the bag (also switching with a held
  item), a Potion used on a Pokémon, clicks.
- Captures: `godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_bag.gd --
  <folder> [es]` saves the menu over a map, the bag's pockets, item menu, quantity, the girl's
  look, give mode, and the runtime's plain scenes.
