class_name TBw2ShopScreen
extends TGameScreen
## B2W2's shop menu (`scrcmd_shop.c`, `ShopUI_*`), over the field: the money at the top left, the
## stock with prices on the right ("Cancel" last), and for the item under the cursor its icon, its
## description and how many are in the bag at the bottom. Interact on an item buys it: "X?
## Certainly. How many would you like?" (`TBw2QuantityScreen`), "X, and you want N. That will be $P.
## OK?", then "Here you are! Thank you!" and "You put away the X in the Y pocket."; ten Poké Balls or
## more add a Premier Ball. Too little money: "You don't have enough money."; no room: "You can't take
## any more of this item.". Cancel or "Cancel" leaves. Built in code.
@warning_ignore_start("integer_division")

const PREMIER_FOR: StringName = &"pokeball"
const PREMIER_BALL: StringName = &"premierball"
const PREMIER_COUNT: int = 10
const MOST: int = 99

var stock: Array[StringName] = []
var cursor: int = 0
var top: int = 0
var busy: bool = false


## Opens the buy menu for `items`; returns when the player leaves it.
static func browse(tree: SceneTree, items: Array[StringName]) -> void:
	var screen: TBw2ShopScreen = TBw2ShopScreen.new()
	screen.stock = items
	screen.opaque = false
	screen.close_on_cancel = false
	TGameScreens.push(tree, screen, &"bw2_shop")
	await screen.closed


func _opened() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func rows() -> int:
	return stock.size() + 1


func move(step: int) -> void:
	cursor = posmod(cursor + step, rows())
	if cursor < top:
		top = cursor
	elif cursor >= top + TBw2ShopStyle.ROWS:
		top = cursor - TBw2ShopStyle.ROWS + 1
	queue_redraw()


func _action(action_name: StringName) -> bool:
	if busy:
		return true
	match action_name:
		&"move_up":
			move(-1)
		&"move_down":
			move(1)
		&"interact":
			if cursor >= stock.size():
				close()
			else:
				buy(stock[cursor])
		&"cancel":
			close()
	return true


## The purchase of one item, with its messages.
func buy(id: StringName) -> void:
	var item: TItem = TItems.item(id)
	if item == null:
		return
	busy = true
	var tree: SceneTree = get_tree()
	var bag: TBag = TBag.current()
	var shown_name: String = item.display_name()
	if bag.money < item.price:
		await TMessage.show(tree, tr(&"BW2_SHOP_NOT_ENOUGH_MONEY"))
		busy = false
		return
	if not bag.has_room(id, 1):
		await TMessage.show(tree, tr(&"BW2_SHOP_NO_ROOM"))
		busy = false
		return
	var most: int = mini(MOST, bag.money / maxi(1, item.price))
	while most > 1 and not bag.has_room(id, most):
		most -= 1
	await TMessage.show(tree, tr(&"BW2_SHOP_HOW_MANY").format({"item": shown_name}), {"hold": true})
	var amount: int = await TBw2QuantityScreen.ask(tree, most, item.price)
	if amount <= 0:
		TMessage.close()
		busy = false
		return
	var total: int = amount * item.price
	var plural: String = item.display_name(amount)
	if not await TMessage.ask(tree, tr(&"BW2_SHOP_CONFIRM").format({"item": plural, "count": amount, "money": total})):
		busy = false
		return
	if not bag.spend(total):
		await TMessage.show(tree, tr(&"BW2_SHOP_NOT_ENOUGH_MONEY"))
		busy = false
		return
	bag.add(id, amount)
	await TMessage.show(tree, tr(&"BW2_SHOP_HERE_YOU_ARE"))
	var pocket: TItemPocket = TItems.pocket(TItems.pocket_of(id))
	await TMessage.show(tree, tr(&"BW2_SHOP_PUT_AWAY").format({"item": plural, "pocket": tr(pocket.title_key) if pocket != null else ""}))
	if id == PREMIER_FOR and amount >= PREMIER_COUNT and TItems.item(PREMIER_BALL) != null and bag.has_room(PREMIER_BALL, 1):
		bag.add(PREMIER_BALL, 1)
		await TMessage.show(tree, tr(&"BW2_SHOP_PREMIER_BALL"))
	busy = false
	queue_redraw()


func _draw() -> void:
	var zoom: float = TBw2ShopStyle.zoom_of(size)
	var font_size: int = TBw2ShopStyle.font_size(zoom)
	var pad: float = 6.0 * zoom
	var money_rect: Rect2 = TBw2ShopStyle.on_screen(TBw2ShopStyle.MONEY_RECT, size)
	TBw2ShopStyle.draw_panel(self, money_rect, TBw2ShopStyle.PANEL, TBw2ShopStyle.PANEL_EDGE, zoom)
	TBw2ShopStyle.text(self, money_rect.position + Vector2(pad, pad + font_size), tr(&"BW2_SHOP_MONEY"), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, TBw2ShopStyle.TEXT_LIGHT)
	TBw2ShopStyle.text(self, money_rect.position + Vector2(0, money_rect.size.y - pad), tr(&"BW2_SHOP_PRICE").format({"money": TBag.current().money}),
		HORIZONTAL_ALIGNMENT_RIGHT, money_rect.size.x - pad, font_size, TBw2ShopStyle.TEXT_LIGHT)
	var list_rect: Rect2 = TBw2ShopStyle.on_screen(TBw2ShopStyle.LIST_RECT, size)
	TBw2ShopStyle.draw_panel(self, list_rect, TBw2ShopStyle.LIST, TBw2ShopStyle.LIST_EDGE, zoom)
	var row_h: float = TBw2ShopStyle.ROW_HEIGHT * zoom
	for line: int in TBw2ShopStyle.ROWS:
		var index: int = top + line
		if index >= rows():
			break
		var row: Rect2 = Rect2(list_rect.position + Vector2(2.0 * zoom, 2.0 * zoom + line * row_h), Vector2(list_rect.size.x - 4.0 * zoom, row_h))
		draw_line(Vector2(row.position.x, row.end.y), row.end, TBw2ShopStyle.ROW_LINE, maxf(1.0, zoom))
		if index == cursor:
			draw_rect(row, TBw2ShopStyle.CURSOR, false, 2.0 * zoom)
		var baseline: float = row.position.y + row_h / 2.0 + font_size * 0.35
		if index >= stock.size():
			TBw2ShopStyle.text(self, Vector2(row.position.x + pad, baseline), tr(&"BW2_SHOP_CANCEL"), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, TBw2ShopStyle.TEXT_DARK)
			continue
		var item: TItem = TItems.item(stock[index])
		if item == null:
			continue
		TBw2ShopStyle.text(self, Vector2(row.position.x + pad, baseline), item.display_name(), HORIZONTAL_ALIGNMENT_LEFT, row.size.x * 0.62, font_size, TBw2ShopStyle.TEXT_DARK)
		TBw2ShopStyle.text(self, Vector2(row.position.x, baseline), tr(&"BW2_SHOP_PRICE").format({"money": item.price}), HORIZONTAL_ALIGNMENT_RIGHT, row.size.x - pad, font_size, TBw2ShopStyle.TEXT_DARK)
	var bottom: Rect2 = TBw2ShopStyle.on_screen(TBw2ShopStyle.BOTTOM_RECT, size)
	bottom.position.x = 0.0
	bottom.size.x = size.x
	draw_rect(bottom, TBw2ShopStyle.PANEL)
	draw_line(bottom.position, Vector2(bottom.end.x, bottom.position.y), TBw2ShopStyle.PANEL_EDGE, 2.0 * zoom)
	if cursor < stock.size():
		var shown: TItem = TItems.item(stock[cursor])
		if shown != null:
			var icon_rect: Rect2 = TBw2ShopStyle.on_screen(TBw2ShopStyle.ICON_RECT, size)
			var icon: Texture2D = shown.get_icon()
			if icon != null:
				draw_texture_rect(icon, icon_rect, false)
			TBw2ShopStyle.text(self, Vector2(icon_rect.position.x, icon_rect.end.y + font_size), tr(&"BW2_SHOP_IN_BAG").format({"count": TBag.current().count(stock[cursor])}),
				HORIZONTAL_ALIGNMENT_LEFT, -1, int(font_size * 0.85), TBw2ShopStyle.TEXT_LIGHT)
			var text_at: Vector2 = Vector2(icon_rect.end.x + pad * 2.0, icon_rect.position.y + font_size * 0.4)
			TBw2ShopStyle.paragraph(self, text_at, tr(shown.description), TBw2ShopStyle.on_screen(TBw2ShopStyle.LIST_RECT, size).end.x - text_at.x, font_size, 3, TBw2ShopStyle.TEXT_LIGHT)
