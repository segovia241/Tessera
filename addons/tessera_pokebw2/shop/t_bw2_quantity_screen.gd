class_name TBw2QuantityScreen
extends TGameScreen
## How many, as B2W2's shop and bag ask it (`ShopUI_ChangeItemAmount`): a window with "x 01" and the
## total price; up and down change it by one, left and right by ten, wrapping between 1 and `most`;
## Interact gives the number, Cancel -1. Built in code, over the screen under it.

var most: int = 1
var price: int = 0
var amount: int = 1


static func ask(tree: SceneTree, most_count: int, unit_price: int) -> int:
	var screen: TBw2QuantityScreen = TBw2QuantityScreen.new()
	screen.most = maxi(1, most_count)
	screen.price = unit_price
	screen.opaque = false
	screen.close_on_cancel = false
	TGameScreens.push(tree, screen, &"bw2_quantity")
	var result: Variant = await screen.closed
	return int(result) if result is int else -1


func _opened() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func change(delta: int) -> void:
	var next: int = amount + delta
	if next > most:
		next = 1 if amount == most else most
	elif next < 1:
		next = most if amount == 1 else 1
	amount = next
	queue_redraw()


func _action(action_name: StringName) -> bool:
	match action_name:
		&"move_up":
			change(1)
		&"move_down":
			change(-1)
		&"move_right":
			change(10)
		&"move_left":
			change(-10)
		&"interact":
			close(amount)
		&"cancel":
			close(-1)
	return true


func _draw() -> void:
	var zoom: float = TBw2ShopStyle.zoom_of(size)
	var rect: Rect2 = TBw2ShopStyle.on_screen(Rect2(158, 104, 96, 28), size)
	TBw2ShopStyle.draw_panel(self, rect, TBw2ShopStyle.LIST, TBw2ShopStyle.LIST_EDGE, zoom)
	var font: Font = get_theme_default_font()
	var font_size: int = TBw2ShopStyle.font_size(zoom)
	var y: float = rect.position.y + rect.size.y / 2.0 + font_size * 0.35
	draw_string(font, Vector2(rect.position.x + 6.0 * zoom, y), tr(&"BW2_SHOP_TIMES").format({"count": "%02d" % amount}), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, TBw2ShopStyle.TEXT_DARK)
	if price > 0:
		draw_string(font, Vector2(rect.position.x, y), tr(&"BW2_SHOP_PRICE").format({"money": price * amount}), HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 6.0 * zoom, font_size, TBw2ShopStyle.TEXT_DARK)
