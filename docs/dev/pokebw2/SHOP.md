# Poké Marts

`TBw2Shop` (addons/tessera_pokebw2/shop) gives scripts `pokemart STOCK`, B2W2's clerk and shop menu
(`scrcmd_shop.c`, the `global_10110` clerk texts, the bag's sell texts):

- "Welcome! May I help you?" with Buy / Sell / No thanks!; after each, "Is there anything else I may
  do for you?"; leaving, "Please come again!".
- Buy: `TBw2ShopScreen`, drawn over the field with the layout of B2W2's shop BGs (money at the top
  left, the light blue list with prices on the right, "Cancel" last; the icon, description and "In
  Bag" count at the bottom). An item: "X? Certainly. How many would you like?" with
  `TBw2QuantityScreen` (up/down 1, left/right 10, wrapping), "X, and you want N. That will be $P.
  OK?", "Here you are! Thank you!", "You put away the X in the Y pocket."; ten Poké Balls or more add
  a Premier Ball. "You don't have enough money." / "You can't take any more of this item.".
- Sell: the bag in choose mode; "X? How many will you sell?", "I can pay $P. Would that be OK?",
  "Turned over the X and received $P." at half the price; an item without a price or a key item: "X?
  Oh, no. I can't buy that.".

STOCK: a script's `mart Name { ITEM_X ... }` block; `BADGE` (or nothing) for the Poké Mart counter's
stock by the badge count (`BADGE_SHOP_DAT_IDS`: 0, 1, 1, 2, 2, 3, 3, 4, 5 over the six lists); a number
for B2W2's other shops. The lists are pokebw2's `res/field/shops/shops.json`, converted to item ids
by `tools/pokebw2/import_marts.py` into `items/data/marts.json`.

Not done: BP shops, move tutors, the department store's floors' own messages, Bargain Pass Power.
