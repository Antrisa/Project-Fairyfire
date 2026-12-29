extends SceneTree
# Run with a rendering driver and --audio-driver Dummy --fixed-fps 60
# --script res://tools/dev/mobile_controls.gd. Uses a fresh host, no player save.
var host
var game
var failed := false


func _initialize() -> void:
	call_deferred("_run")


func _rect(id: String) -> Rect2:
	for hit in host.hits:
		if hit[0] == id:
			return hit[1]
	return Rect2()


func _check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error(what)


func _frame() -> void:
	host.canvas.queue_redraw()
	await RenderingServer.frame_post_draw


func _finger(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.device = InputEvent.DEVICE_ID_EMULATION
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = at
	e.pressed = down
	host.handle_input(e)


func _tap(id: String) -> void:
	var r := _rect(id)
	_check(r.has_area(), "Missing button: " + id)
	_finger(r.get_center(), true)
	_finger(r.get_center(), false)
	await _frame()


func _trade_tap(id: String) -> void:
	var targets: Array = host.menu_hits.filter(func(t): return t[0] == id)
	_check(targets.size() == 1, "Trade target " + id)
	if targets.is_empty():
		return
	var at: Vector2 = targets[0][1].get_center()
	_finger(at, true)
	_finger(at, false)
	host.top.queue_redraw()
	await _frame()


func _run() -> void:
	if not InputMap.has_action("cancel"):
		InputMap.add_action("cancel")
	host = preload("res://scripts/host.gd").new()
	root.add_child(host)
	host.start()
	host.set_process(false)
	game = host.game
	game._opening_close()
	game._fresh_run()
	game.spells = ["flip", "peek", "ward", "echo", "redraw"]
	game._begin_round()
	game.phase = "turn"
	game.mine = [game._sample(7, 0), game._sample(5, 2)]
	game.held = [{"id": "gilt", "dark": false}]
	host.touch = false
	await _frame()
	_check(_rect("hit").size == Vector2(40, 20) and _rect("cast/flip").size.y == 19, "Desktop layout")
	host.touch = true
	await _frame()
	_check(_rect("hit").size.y == 44 and _rect("cast/flip").size.y == 27, "Mobile layout")
	_check(_rect("split").end.x < game.seat_row.position.x, "Patrons clear of Split")
	_check(_rect("cast/redraw").end.y < _rect("held/0").position.y, "Charm clearance")
	await _tap("cast/flip")
	_check(game.charges.flip == 1 and host.touch_armed == "cast/flip", "First tap only selects")
	_check(_rect("touch_confirm").position.y > _rect("held/0").end.y, "Confirm clearance")
	await _tap("cast/peek")
	_check(host.touch_armed == "cast/peek" and not game.peeked, "Switch selection")
	_finger(Vector2(160, 200), true)
	_finger(Vector2(160, 200), false)
	await _frame()
	_check(host.touch_armed == "" and not _rect("touch_confirm").has_area(), "Cancel on felt")
	await _tap("cast/flip")
	var at := _rect("touch_confirm").get_center()
	_finger(at, true)
	_finger(Vector2(160, 200), false)
	_check(game.charges.flip == 1, "Sliding off Confirm cancels the press")
	await _tap("touch_confirm")
	_check(game.charges.flip == 0 and game.mine[-1].neg and host.touch_armed == "", "Confirm once")
	await _tap("cast/flip")
	_check(not _rect("touch_confirm").has_area(), "Spent spell cannot re-arm")
	await _tap("cast/ward")
	await _tap("cast/ward")
	_check(game.warded and game.charges.ward == 0 and host.touch_armed == "", "Double tap")
	await _tap("held/0")
	_check(game.armed == 0 and host.touch_armed == "", "Targeted charm waits for a card")
	await _tap("cast/peek")
	game.phase = "bet"
	await _frame()
	_check(host.touch_armed == "" and not _rect("touch_confirm").has_area(), "No stale selection")
	await _tap("held/0")
	_check(game.held.size() == 1 and host.touch_armed == "held/0", "Preview charm")
	await _tap("touch_confirm")
	_check(game.held.size() == 1 and game.phase == "pick", "Keep the charm until a target is accepted")
	var target: Dictionary = game.pick_cards[0]
	await _tap("pick/0")
	_check(game.held.is_empty() and target.gilt and game.phase == "bet", "Confirm charm on its target")
	host.menu = host.Menus.new(host, null)
	game.phase = "turn"
	game.held = [{"id":"ember", "dark":false}]
	game.mine = [game._card(7, 0), game._card(8, 1)]
	game.mine[0].silver = true
	game.mine[0].rainbow = true
	await _frame()
	await _tap("held/0")
	await _tap("hand/0")
	host.top.queue_redraw()
	await _frame()
	await _trade_tap("no")
	_check(game.held.size() == 1 and game.mine[0].silver, "Touch Cancel keeps original and charm")
	await _tap("hand/0")
	host.top.queue_redraw()
	await _frame()
	await _trade_tap("yes")
	_check(game.held.is_empty() and game.mine[0].get("ember",0) == 3 and not game.mine[0].has("silver") and game.mine[0].rainbow, "Touch Replace keeps Rainbow")
	host.menu = null
	game.phase = "shop"
	game.gold = 100
	game._stock()
	await _frame()
	var price := int(game.shop_items[0].price)
	at = _rect("buy/0").get_center()
	_finger(at, true)
	host._touch_hold(0.5)
	_finger(at, false)
	_check(game.gold == 100 and host.touch_armed == "", "Hold only reads")
	await _tap("buy/0")
	_check(game.gold == 100 and host.touch_armed == "buy/0", "Price preview")
	await _tap("touch_confirm")
	_check(game.gold == 100 - price and game.shop_items[0].sold, "Confirmed purchase")
	price += int(game.shop_items[1].price)
	await _tap("buy/1")
	await _tap("buy/1")
	_check(game.gold == 100 - price and game.shop_items[1].sold, "Double tap purchase")
	print("Mobile controls: ", "FAIL" if failed else "PASS")
	host.game = null
	game = null
	host.queue_free()
	await process_frame
	quit(1 if failed else 0)
