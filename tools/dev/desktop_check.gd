extends SceneTree
# godot --headless --audio-driver Dummy --script res://tools/dev/desktop_check.gd
# Use the real host's hit boxes and input dispatch without touching a player's save or mouse.
const Host = preload("res://scripts/host.gd")
const Game = preload("res://scripts/arcade_cards.gd")
var view := SubViewport.new()
var host := Host.new()
var game
var failed := false
var checks := 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed = true
		push_error(what)


func _click(id: String) -> void:
	host.canvas.queue_redraw()
	await process_frame
	await process_frame
	var at := Vector2.ZERO
	for hit in host.hits:
		if hit[0] == id and hit[2]:
			at = hit[1].get_center()
			break
	_check(at != Vector2.ZERO, "No enabled hit box for " + id)
	if at == Vector2.ZERO:
		return
	var move := InputEventMouseMotion.new()
	move.position = at
	view.push_input(move, true)
	host.handle_input(move)
	_check(host.hover == id, "Mouse missed " + id)
	for down in [true, false]:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.position = at
		button.pressed = down
		host.handle_input(button)


func _drag_offer(id: String, end: Vector2) -> void:
	host.canvas.queue_redraw()
	await process_frame
	await process_frame
	var start := Vector2.ZERO
	for hit in host.hits:
		if hit[0] == id and hit[2]:
			start = hit[1].get_center()
	_check(start != Vector2.ZERO, "Draggable offer exists")
	for at in [start, end]:
		var motion := InputEventMouseMotion.new()
		motion.position = at
		view.push_input(motion, true)
		host.handle_input(motion)
		host.canvas.queue_redraw()
		await process_frame
		await process_frame
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.pressed = at == start
		host.handle_input(click)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	host.handle_input(event)


func _deal() -> void:
	host.best = {}
	host.start()
	game = host.game
	game.rng.seed = 10455
	game._fresh_run()
	game._to_bet()
	game.af_kind = ""
	game.shift_done = true
	game.clock = 65
	game.enter_at = -10
	game.said_t = 0


func _pair() -> void:
	_deal()
	_key(KEY_2)
	_check(game.phase == "deal" and game.stake == game._bets()[1], "Number key selects middle bet")
	game.queue.clear()
	game.phase = "turn"
	game.mine = [game._sample(4, 0), game._sample(4, 1)]
	game.theirs = [game._sample(6, 2), game._sample(10, 3)]
	game.pile = [game._sample(3, 0), game._sample(7, 1)]


func _type_check() -> void:
	for id in Game.PATRONS:
		var name: String = game._describe("patron/" + id)[1]
		_check(name == Game.Words.t(Game.PATRONS[id][0]) and host.width(name, "strong") <= 304, "Patron inspector " + id)
	for tab in Game.BOOK_TABS:
		var kind: String = tab[1]
		for id in game._book_ids(kind):
			var page: String = kind + "/" + id
			var text: String = Game.DEALERS[id][1] if kind == "dealer" else game._describe(page)[2]
			var rows := host.lines(412, text, "label")
			_check(rows <= (2 if kind == "dealer" else 3), "Grimoire rule overlaps a row for " + page)
			if Game.UNLOCKS.has(page):
				_check(host.lines(412, "To unlock: " + str(Game.UNLOCKS[page]), "label") <= 1, "Long unlock for " + page)


func _check_action_row() -> void:
	var initial: String = Game.Words.locale
	_pair()
	game.patrons = ["cat", "moonhare", "harper", "echo", "spider", "moth"]
	game.dark = ["patron/moth"]
	for language in Game.Words.CODES:
		Game.Words.choose(language)
		host.canvas.queue_redraw()
		await process_frame
		await process_frame
		var previous := Rect2()
		var labels := {"hit":"Hit", "stand":"End turn", "double":"Double", "split":"Split"}
		for id in labels:
			var rect := Rect2()
			for hit in host.hits:
				if hit[0] == id:
					rect = hit[1]
			_check(rect.size.y >= 28 and game.felt_at.encloses(rect), "Action size: " + id)
			_check(not rect.intersects(game.seat_row), "Action touches a Patron: " + id)
			_check(host.width(labels[id], "action") * 0.8 <= rect.size.x - 8, "Label fit: " + language + "/" + id)
			if previous.has_area():
				_check(rect.position.x - previous.end.x == 4 and rect.position.y == previous.position.y, "Action spacing")
			_check(host._hit_at(rect.position + Vector2(3,3)) == id and host._hit_at(rect.end - Vector2(3,3)) == id, "Click near top and bottom: " + id)
			previous = rect
	Game.Words.choose(initial)


func _shop_hover(id: String) -> void:
	host.hover = id
	host.canvas.queue_redraw()
	await process_frame
	await process_frame


func _check_shop_tips() -> void:
	var initial: String = Game.Words.locale
	_deal()
	game._enter_shop()
	game.next_dealer = "changeling"
	game.patrons = ["horn", "harper", "echo", "bee", "spider"]
	game.harp_stacks = 1
	game.spells = ["nudge", "peek", "echo", "trim", "glimpse"]
	game.dark = ["spell/glimpse"]
	game.seals["glimpse"] = "gold"
	game.held = [{"id":"silver", "dark":false}]
	for language in Game.Words.CODES:
		Game.Words.choose(language)
		for id in ["seat/1", "seat/2", "cast/peek", "cast/glimpse", "held/0", "deckview"]:
			await _shop_hover(id)
			var box: Rect2 = game.market.shop_tip_rect(game)
			var preview: Rect2 = game.market.next_panel_rect(game)
			_check(not game.tip.is_empty() and game.side_at.encloses(box), "Framed shop tip " + language + "/" + id)
			_check(box.end.y < preview.position.y, "Next dealer stays visible " + id)
			for hit in host.hits:
				if hit[0] == id:
					_check(not box.intersects(hit[1]), "Focus stays visible " + id)
			if id == "held/0":
				_check(box.end.y < game.held_y, "Charm stays visible")
		await _click("seat/1")
		await _shop_hover("seat/1")
		_check(game.sell_what == "seat/1" and game.tip.is_empty(), "No duplicate Harper description on sale")
		_check(game._patron_status("harper").contains("1.5"), "Sale keeps current Harper multiplier")
		await _shop_hover("seat/2")
		_check(not game.tip.is_empty(), "Still inspect the next Patron")
		await _click("seat/1")
		await _click("cast/peek")
		await _shop_hover("cast/peek")
		_check(game.sell_what == "spell/peek" and game.tip.is_empty(), "No duplicate spell description on sale")
		game.seals["peek"] = "red"
		await _shop_hover("cast/peek")
		_check(not game.tip.is_empty(), "Selected spell keeps its seal explanation")
		game.seals.erase("peek")
		await _click("cast/peek")
	Game.Words.choose(initial)
	host.hover = ""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	seed(10455)
	var main := preload("res://scripts/main.gd").new()
	main._setup_input()
	main.free()
	view.size = Vector2i(640, 360)
	root.add_child(view)
	view.add_child(host)
	host.set_process(false)
	_deal()
	_type_check()
	await _check_action_row()
	await _check_shop_tips()
	_pair()
	game.spells = ["swap"]
	game.charges = {"swap": 1}
	var expected := Game.CardReadout.projected(game, game.theirs[0], false)
	await _click("cast/swap")
	_check(str(game._my_total()) == expected and game.charges.swap == 0, "Switch click matches forecast")
	game.patrons = ["bowerbird","fetch"]
	game.held = [{"id":"crystal","dark":false},{"id":"banish","dark":false}]
	for j in 8: game.held.append({"id":"ember", "dark":true})
	_check(Game.CharmBar.sockets(game) == 11, "Ten Charms plus a free regular slot")
	var before: int = game.gold
	await _click("charm_page")
	_check(game.charm_bar.page == 1 and game.gold == before, "Show more Charms")
	await _click("held/9")
	_check(game.armed == 9, "Last shadow copy is selectable")
	await _click("hand/1")
	_check(game.mine[1].get("ember",0) == 3 and game.gold == before-2 and game.held.size()==9, "Use one selected shadow")
	_deal()
	await _click("bet/0")
	_check(game.phase == "deal" and game.stake == game._bets()[0], "Click selects low bet")
	_pair()
	await _click("cast/peek")
	_check(game.peeked and game.charges.peek == 0, "Click casts Peek once")
	_check(not host.touch and host.touch_armed.is_empty(), "Mouse must stay in desktop mode")
	_key(KEY_1)
	_check(game.mine.back().neg and game.charges.flip == 0, "First spell shortcut")
	await _click("hit")
	_check(game.mine.size() == 3, "Hit click draws a card")
	_key(KEY_S)
	_check(game.phase == "dealer", "End turn shortcut")
	_pair()
	_key(KEY_P)
	_check(game.split_wait.size() == 1 and game.mine.size() == 2, "Split shortcut")
	_pair()
	_key(KEY_D)
	_check(game.doubled and game.mine.size() == 3, "Double shortcut")
	_pair()
	_key(KEY_H)
	_check(game.mine.size() == 3, "Hit shortcut")
	await _click("deckview")
	_check(game.deck_view, "Click opens deck")
	_key(KEY_SPACE)
	_check(not game.deck_view and game.phase == "turn", "Space returns to table")
	game.phase = "shop"
	game._reserve_next()
	game._stock()
	game.shop_items[0] = {"kind": "patron", "id": "magpie", "price": 6, "sold": false}
	var was: int = game.gold
	await _click("buy/0")
	_check(game.gold == was and game.market.pinned, "Clicking pins without spending")
	await _click("market_accept")
	_check(game.patrons.has("magpie") and game.gold == was - 6, "Buy button purchases exactly once")
	_deal()
	game.oath = 1
	game._fresh_run()
	_key(KEY_2)
	_check(game.stake == 3 and game.pursuit_unit == 0, "Hunt key 2 is High")
	game._to_bet()
	_key(KEY_3)
	_check(game.pursuit_unit == 1 and game.stake == 3, "Hunt key 3 is Pursuit")
	game._to_bet()
	await _click("bet/2")
	_check(game.pursuit_unit == 1 and game.phase == "deal", "Click Pursuit")
	game._to_bet()
	game.resume_to = "shop"
	game.patrons = ["magpie"]
	game.seats = 1
	game._open_pack("patron")
	game.pack_choices = ["patron/bee", "patron/mouse", "patron/firefly"]
	game.pack_at = game.clock - 4
	await _click("seat/0")
	await _click("sell")
	await _click("pack/2")
	_check(game.patrons.is_empty() and game.pack_left == 1, "Inspect without consuming a pick")
	await _click("market_accept")
	_check(game.phase == "shop" and game.patrons == ["firefly"], "Sell a patron while choosing a pack")
	game.spells = ["flip","peek"]
	game.max_spells = 2
	game._open_pack("spell")
	game.pack_at = game.clock - 4
	game.pack_choices = ["spell/trim", "spell/ward", "spell/redraw"]
	await _click("cast/flip")
	await _click("sell")
	await _click("pack/1")
	await _click("pack/1")
	_check(game.spells == ["peek", "ward"] and game.phase == "shop", "Sell a spell while choosing a pack")
	_deal()
	game.phase = "shop"
	game.next_dealer = "puck"
	game.patrons.clear()
	game.gold = 100
	game.shop_items = [{"kind":"patron", "id":"horn", "price":6, "sold":false}, {"kind":"patron", "id":"harper", "price":6, "sold":false}]
	await _drag_offer("buy/1", Vector2(540, 146))
	_check(game.gold == 100 and game.patrons.is_empty(), "No spending on the wrong bar")
	await _drag_offer("buy/1", game.seat_row.get_center())
	_check(game.gold == 94 and game.patrons == ["harper"] and game.shop_items[1].sold, "Drop a Patron into the bar")
	game._open_pack("spell")
	game.resume_to = "shop"
	game.pack_at = game.clock - 4
	game.pack_choices = ["spell/trim", "spell/ward", "spell/redraw"]
	await _drag_offer("pack/1", game.side_at.position + Vector2(50, 98))
	_check(game.spells.has("ward") and game.phase == "shop" and game.gold == 94, "Drop a spell onto the sidebar")
	game._open_pack("charm")
	game.pack_at = game.clock - 4
	game.pack_choices = ["charm/clover", "charm/gilt", "charm/ace"]
	await _drag_offer("pack/0", Vector2(game.side_at.get_center().x, game.held_y + 24))
	_check(game.held.size() == 1 and game.held[0].id == "clover" and game.phase == "shop", "Drop a charm into inventory")
	game.phase = "over"
	game.beaten = ["Sorrel"]
	game.dealer = "puck"
	await _click("record_all")
	_check(game.record_all, "See more with a single dealer")
	_key(KEY_ESCAPE)
	_check(not game.record_all, "Return without restarting")
	host.game = null
	game = null
	view.queue_free()
	await process_frame
	print("Desktop checks: ", "FAIL" if failed else "PASS", " (", checks, ")")
	quit(1 if failed else 0)
