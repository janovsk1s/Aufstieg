extends SceneTree
class Market:
	extends "res://laden.gd"
	func save_game():pass
	func delay_save():pass
var b
var failures=[]
var screens=0
func _initialize():
	call_deferred("run_all")
func check_layout():
	for entry in b.ui_boxes:
		if entry[0].get_minimum_size().y>entry[1]+4:failures.append(entry[0].text)
	screens+=1
func press(key):
	if not b.hooks.has(key):
		failures.append("missing "+key)
		return
	b.hooks[key].pressed.emit()
	check_layout()
func load_snapshot():
	b.s.shop=JSON.parse_string(JSON.stringify(b.s.shop))
	b.shop_view()
	check_layout()
func run_all():
	b=Market.new()
	root.add_child(b)
	b.auto=true
	b.setup_ui()
	b.shop_view()
	check_layout()
	press("shop_price0")
	press("shop_price2")
	press("shop_sign")
	press("shop_need")
	press("shop_plus")
	press("shop_minus")
	press("shop_max")
	press("shop_reset")
	press("shop_resume")
	press("shop_reset")
	press("shop_confirm")
	for market in 3:
		for n in [[35,12,50,8,23],[30,33,12,44,9],[35,18,50,21,6]][market]:
			b.knobs[0].value=n
			load_snapshot()
			if b.s.shop.buy!=n:failures.append("quantity")
			press("shop_sell")
			load_snapshot()
			press("shop_next")
			load_snapshot()
			await process_frame
		print("Market ",market," sales ",b.s.shop.sold," cash ",b.s.shop.cash," wins ",b.s.shop.wins," best ",b.s.shop.best)
		if b.s.shop.wins!=market+1:failures.append("wins")
		press("shop_change")
	for i in 5:
		press("shop_sell")
		press("shop_next")
		await process_frame
	if b.s.shop.won:failures.append("false positive")
	press("shop_restart")
	if b.s.shop.wins!=3:failures.append("wins forgotten")
	print(screens," screens, ",failures.size()," errors ",failures.slice(0,3))
	quit(0 if failures.is_empty() else 1)

