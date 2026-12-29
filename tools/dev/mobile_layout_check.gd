extends "res://tools/dev/mobile_controls.gd"
# Run with a rendering driver, --audio-driver Dummy --fixed-fps 60
# --script res://tools/dev/mobile_layout_check.gd. Like mobile_controls, no save I/O.
const Layout = preload("res://scripts/mobile_layout.gd")
const PHONE := Vector2(2340, 1080)
const CAMERA := Rect2(84, 0, 2256, 1080)
const LEFT := Rect2(96, 0, 2244, 1032)
const RIGHT := Rect2(0, 0, 2244, 1032)
var saved_run = null
var volumes := {"master": 1.0, "music": 0.8, "sounds": 1.0}


# Minimal menu callbacks for a fresh game.
func is_web() -> bool:
	return false


func saved_run_line() -> String:
	return "Fair Deck. Dealer 1. Game 1. 12 gold"


func new_run() -> void:
	game._opening_close()
	game._to_decks()


func _frame() -> void:
	host.top.queue_redraw()
	await super._frame()


func _finger(at: Vector2, down: bool) -> void:
	# Real mobile events reach the root in physical pixels.
	super._finger(host.transform * at, down)


func _menu_rect(id: String) -> Rect2:
	for hit in host.menu_hits:
		if hit[0] == id:
			return hit[1]
	return Rect2()


func _menu_tap(id: String) -> void:
	var r := _menu_rect(id)
	_check(r.has_area(), "Missing menu button " + id)
	_finger(r.get_center(), true)
	_finger(r.get_center(), false)
	await _frame()


func _geometry(window: Vector2, safe: Rect2, expected: Vector2) -> void:
	var fit := Layout.fit(window, safe)
	var layer: Transform2D = fit.transform
	var content := Rect2(Vector2.ZERO, fit.size)
	var screen := Rect2(Vector2.ZERO, window)
	var usable := screen.intersection(safe)
	if not usable.has_area():
		usable = screen
	_check(content.size == expected, "Wrong logical size for %s / %s: %s" % [window, safe, content])
	_check(usable.grow(0.01).encloses(layer * content), "Safe area overflow at %s" % window)
	_check(is_equal_approx(layer.x.x, layer.y.y), "Stretched art at %s" % window)
	_check((layer * Rect2(fit.backdrop)).grow(0.01).encloses(screen), "Missing background at %s" % window)


func _resize(window: Vector2, safe := Rect2()) -> void:
	root.size = Vector2i(window)
	await process_frame
	host._fit_window(window, safe)
	await _frame()
	for hit in host.hits + host.menu_hits:
		if hit[2]:
			_check(host.view.encloses(hit[1]), "Off-screen button %s at %s" % [hit[0], window])


func _opening_edges() -> void:
	for safe in [CAMERA, Rect2(0, 0, 2256, 1080), LEFT, RIGHT, Rect2()]:
		await _resize(PHONE, safe)
		var op = game.opening
		var pad: Vector2 = op.overscan
		var painted := Rect2(op.position - pad, Layout.BASE + 2.0 * pad)
		_check(painted.encloses(host.backdrop), "Opening misses physical screen edge %s" % safe)
		_check(host.view.encloses(Rect2(op.position, Layout.BASE)), "Title outside safe area")
		_check(is_equal_approx(host.mobile_type.scale, host.transform.x.x), "Font scale")
	_check(host.width("WWW", "micro") > host.width("iii", "micro"), "Mobile type metrics")


func _story_edges() -> void:
	# Compare the same paused deck picker with and without Sorrel's dialogue.
	# The extra sky at the camera and the outer border must darken together.
	var page: int = game.hunt_story
	var shaded := root.get_texture().get_image()
	game.hunt_story = -1
	await _frame()
	var base := root.get_texture().get_image()
	game.hunt_story = page
	await _frame()
	var w := base.get_width()
	var h := base.get_height()
	var samples := [Vector2i(4, h >> 1), Vector2i(w - 5, h >> 1),
			Vector2i(w >> 1, 4), Vector2i(w >> 1, h - 5)]
	for point: Vector2i in samples:
		var wanted := base.get_pixelv(point).blend(Color(0.04, 0.02, 0.08, 0.72))
		var diff := shaded.get_pixelv(point) - wanted
		_check(maxf(absf(diff.r), maxf(absf(diff.g), absf(diff.b))) < 0.02, "Story shade misses %s" % point)


func _read_book() -> void:
	var patrons: Array = game._book_ids("patron")
	var key := "patron/" + str(patrons[1])
	game._saw("patron/" + str(patrons[0]))
	game._saw(key)
	await _tap("book")
	var cell := _rect("book_entry/" + key)
	# The eight-column page has taller cards than the old six-column icon grid.
	_check(cell.size.x >= 54 and cell.size.y >= 82, "Full Grimoire Patron target")
	var left := _rect("book_entry/patron/" + str(patrons[0]))
	_check(not left.intersects(cell), "Adjacent Patron taps stay separate")
	_check(host._finger_hit(cell.position + Vector2(2, 2)) == "book_entry/" + key, "Patron corner tap")
	await _tap("book_entry/" + key)
	await _frame()
	_check(game.book_focus == key, "Grimoire keeps selected entry after release")
	await _tap("book_leaf/1")
	_check(game.book_page == 1 and game.book_focus == "", "Grimoire clears off-page selection")
	for i in range(1, game.BOOK_TABS.size()):
		await _tap("book_tab/%d" % i)
		_check(game.book_page == 0 and game.book_tab == i, "Grimoire tab %d" % i)
	await _tap("book_close")
	_check(game.phase == "decks" and _rect("deck_go").has_area(), "Exit Grimoire")


func _large_cards() -> void:
	game.armed = 0
	await _frame()
	var target := _rect("hand/1")
	_check(target == game._play_rect(1, 2) and target.size == Vector2(40, 56), "Player card hit box")
	_check(game._play_size(true) == Vector2(35, 49), "Larger dealer cards")
	_check(target.end.y < game._seat_rect(0).position.y, "Hand clears patron row")
	_check(game._play_rect(5, 6, true).end.x < game._shoe_at().x, "Long dealer hand clears shoe")
	var corner := target.end - Vector2(3, 3)
	_finger(corner, true)
	_finger(corner, false)
	await _frame()
	_check(game.held.is_empty() and game.mine[1].gilt and not game.mine[0].gilt, "Charm at enlarged corner")
	# A long hand must still leave room for all three resting hands and Peek.
	game.peeked = true
	game.split_wait = [[game._sample(8, 2)], [game._sample(3, 2)]]
	game.split_done = [{"stake": 3, "cards": [game._sample(8, 3), game._sample(10, 2)]}]
	_check(game._play_rect(0, 6).position.x >= game.felt_at.position.x + 76, "Wager space")
	_check(game._play_rect(5, 6).end.x <= game._player_right(), "Split hands and Peek have room")
	game.peeked = false
	game.split_wait = []
	game.split_done = []
	game.mine[1].gilt = false
	game.card_turn.clear()
	game.held = [{"id": "gilt", "dark": false}]


func _hunt_and_packs(window: Vector2, safe: Rect2, capacity: int) -> void:
	host._fit_window(window, safe)
	game.oath = 4 if capacity == 3 else 1
	game._fresh_run()
	game.clock = 65.0
	game.enter_at = -10
	game.said_t = 0.0
	game.gold = 100
	game.seats = 5
	game.patrons = ["bee", "cat", "mouse", "magpie", "harper"]
	game.spells = ["flip", "peek", "echo", "trim", "ward"].slice(0, capacity)
	if capacity == 5:
		game.max_spells = 5    # v5 checkpoint
	_check(game._spells_used() == game.max_spells, "Full loadout at %d slots" % capacity)
	await _frame()
	for id in game.spells:
		var row := _rect("cast/" + id)
		_check(row.size.y == (27 if capacity == 5 else 34) and row.end.y < game.held_y, "Full phone row for " + id)
	_check(_rect("bet/2").end.x < _rect("seat/0").position.x and not _rect("bet/3").has_area(), "Three Hunt buttons clear the first patron")
	await _tap("bet/2")
	_check(game.phase == "deal" and game.pursuit_unit == 1 and game.stake == 3, "Tap Pursuit at table one")
	game._to_bet()
	game.phase = "shop"
	game.shop_items = [{"kind": "pack", "id": "mega_patron", "price": 10, "sold": false}]
	game._reserve_next()
	await _frame()
	await _tap("buy/0")
	await _tap("touch_confirm")
	_check(game.phase == "pack" and game.gold == 90 and game.pack_left == 2, "Open a pack with full seats")
	game.pack_choices = ["patron/hare", "patron/gancanagh", "patron/ghillie", "patron/firefly", "patron/wisp"]
	game.pack_at = game.clock - 3.0
	await _frame()
	await _tap("seat/1")
	_check(game.sell_what == "seat/1" and game.patrons.size() == 5, "Patron tap only selects")
	_check(_rect("sell").size.y >= 36 and not _rect("sell").intersects(_rect("skip")) and not _rect("sell").intersects(_rect("pack/0")), "Sell is clear of Skip and all picks")
	var miss := _rect("sell").end - Vector2(-1, 8)
	_finger(miss, true)
	_finger(miss, false)
	_check(game.patrons.size() == 5 and game.pack_left == 2, "A near miss cannot sell or skip")
	await _tap("sell")
	# The three-slot setup uses Dear Market. First-visit Cat and Bee resale is 2 + 1 there, 3 + 3 otherwise.
	var after_cat := 92 if capacity == 3 else 93
	var after_sales := 95 if capacity == 3 else 98
	_check(game.gold == after_cat and game.pack_left == 2 and game.pack_choices.size() == 5 and not game.patrons.has("cat"), "Sale leaves every option available")
	await _tap("pack/0")
	_check(host.touch_armed == "pack/0" and game.pack_left == 2, "Inspect before keeping")
	await _tap("touch_confirm")
	_check(game.patrons.has("hare") and game.pack_left == 1, "Use the open seat")
	await _tap("seat/0")
	await _tap("sell")
	await _tap("pack/0")
	await _tap("pack/0")
	_check(game.patrons.has("gancanagh") and game.phase == "shop", "Keep both mega picks")
	game._open_pack("spell")
	game.pack_at = game.clock - 3.0
	game.pack_choices = ["spell/hex", "spell/redraw", "spell/tithe"]
	await _frame()
	await _tap("cast/flip")
	_check(game.sell_what == "spell/flip" and host.touch_armed == "" and not _rect("touch_confirm").has_area(), "Select a spell for sale without casting")
	await _tap("sell")
	await _tap("pack/1")
	await _tap("touch_confirm")
	_check(game.phase == "shop" and game.spells.has("redraw") and not game.spells.has("flip") and game.gold == after_sales, "Sell and replace a spell from a full row")
	game._open_pack("patron")
	game.pack_at = game.clock - 3.0
	game.pack_choices = ["patron/hare", "patron/toad", "patron/firefly"]
	await _frame()
	var seat := _rect("seat/0").get_center()
	_finger(seat, true)
	host._touch_hold(0.5)
	_finger(seat, false)
	_check(game.sell_what == "" and game.patrons.size() == game.seats, "Holding only reads a patron")
	for id in ["seat/0", "cast/peek"]:
		_finger(_rect(id).get_center(), true)
		var motion := InputEventMouseMotion.new()
		motion.device = InputEvent.DEVICE_ID_EMULATION
		motion.position = host.transform * game.trash_at.get_center()
		host.handle_input(motion)
		_finger(game.trash_at.get_center(), false)
		await _frame()
	_check(game.patrons.size() == 4 and game.spells.size() == capacity - 1 and game.gold == after_sales, "Discarding a patron or spell does not sell it")
	_check(game.pack_left == 1 and game.pack_choices.size() == 3, "Discard keeps the pack open")
	await _tap("pack/2")
	await _tap("pack/2")
	_check(game.patrons.has("firefly") and game.phase == "shop", "Pick after a discard")


func _window_bars() -> void:
	var bars := preload("res://scripts/window_bars.gd").new()
	var combined := Rect2(84,72,2172,1008)
	var opposite := Rect2(0,0,2256,1080)
	_check(bars.usable(PHONE,CAMERA) == CAMERA, "Cutout before Android attaches")
	bars._received(Vector2i(PHONE),Rect2i(0,72,2256,1008),0)
	_check(bars.usable(PHONE,CAMERA) == combined, "Clock, cutout and right navigation bar")
	_check(bars.usable(PHONE,combined) == combined, "Insets counted only once")
	bars._received(Vector2i.ZERO,Rect2i(),0)
	_check(bars.usable(PHONE,CAMERA) == combined, "Ignore detached Android window")
	var smaller := Vector2(1560,720)
	_check(bars.usable(smaller,Rect2()) == Rect2(), "Discard stale measurements on resize")
	bars._received(Vector2i(PHONE),Rect2i(84,72,2256,1008),0)
	_check(bars.usable(PHONE,opposite) == combined, "Clock, left navigation bar and opposite cutout")
	bars._received(Vector2i(PHONE),Rect2i(0,0,2340,1080),0)
	_check(bars.usable(PHONE,opposite) == opposite, "Immersive fallback on devices with no stable inset")


func _run() -> void:
	_window_bars()
	if not InputMap.has_action("cancel"):
		InputMap.add_action("cancel")
	_geometry(PHONE, Rect2(), Vector2(780, 360))
	_geometry(PHONE, CAMERA, Vector2(752, 360))
	_geometry(PHONE, LEFT, Vector2(782, 360))
	_geometry(PHONE, RIGHT, Vector2(782, 360))
	_geometry(Vector2(1280, 720), Rect2(), Vector2(640, 360))
	_geometry(Vector2(2400, 1080), Rect2(), Vector2(800, 360))
	_geometry(Vector2(2520, 1080), Rect2(), Vector2(840, 360))
	_geometry(Vector2(2560, 1600), Rect2(), Vector2(640, 400))
	_geometry(Vector2(1440, 1080), Rect2(), Vector2(640, 480))
	_geometry(Vector2(3000, 1080), Rect2(), Vector2(840, 360))
	_geometry(PHONE, Rect2(5000, 0, 100, 100), Vector2(780, 360))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	host = preload("res://scripts/host.gd").new()
	host.adaptive = true
	root.add_child(host)
	host.start()
	host.set_process(false)
	game = host.game
	host.menu = preload("res://scripts/menus.gd").new(host, self)
	game._title_go()
	host.move_child(host.top, -1)
	host.menu.title_in = 1.0
	await _opening_edges()
	await _resize(PHONE, LEFT)
	_check(host.touch and _menu_rect("new").size.y >= 40, "Touch title")
	saved_run = {}
	await _frame()
	_check(_menu_rect("continue").size.y >= 36 and _menu_rect("credits").end.y <= 340, "Saved title")
	var real = game
	var old_best: Dictionary = host.best.duplicate(true)
	await _menu_tap("practice")
	_check(host.menu.top() == "lesson", "How to play from title")
	for step in 10:
		if step == 1:
			await _resize(PHONE, RIGHT)
			await _menu_tap("lesson_back")
			await _menu_tap("lesson_next")
		_check(host.menu.practice.game.first_hand.index == step, "Replay order")
		await _menu_tap("lesson_next")
	_check(host.menu.practice == null and host.menu.title_menu(), "Return from practice")
	_check(host.best == old_best and host.game == real and saved_run == {}, "Keep Continue and first-run help")
	await _menu_tap("settings")
	_check(_menu_rect("back").has_area() and not _menu_rect("windowed").has_area(), "Phone settings")
	await _menu_tap("back")
	saved_run = null
	await _menu_tap("new")
	_check(game.phase == "decks" and game.hunt_story == 0, "Menu opens tutorial")
	await _story_edges()
	for pages in [game.INTRO_STORY, game.HUNT_STORY]:
		if pages == game.HUNT_STORY:
			await _resize(PHONE, RIGHT)
			game._story_open(pages, game.HUNT_STORY_FACES, "cards_hunt_told", "On to the Hunt")
			await _frame()
			await _story_edges()
		var next := _rect("hunt_story")
		_check(next.size.y >= 38 and host.view.encloses(next), "Tutorial button")
		for i in pages.size():
			_check(next == _rect("hunt_story") and game.hunt_story == i, "Stable tutorial page %d" % i)
			await _tap("hunt_story")
		_check(game.hunt_story == -1, "Finishes tutorial")
	_check(_rect("deck_go").has_area(), "Deck screen after tutorial")
	await _resize(PHONE, LEFT)
	await _read_book()
	game.rng.seed = 10
	game._fresh_run()
	game.spells = ["flip", "peek", "ward", "echo", "redraw"]
	game._begin_round()
	game.phase = "turn"
	game.mine = [game._sample(7, 0), game._sample(5, 2)]
	game.held = [{"id": "gilt", "dark": false}]
	for size in [Vector2(1280, 720), Vector2(1920, 1200), Vector2(1440, 1080), Vector2(2520, 1080), PHONE]:
		await _resize(size)
		_check(game.felt_at.size == Vector2(456, 319), "Stage proportions at %s" % size)
		_check(game.side_at.end.x == host.view.end.x - 10, "Sidebar alignment at %s" % size)
		_check(_rect("cast/redraw").end.y < _rect("held/0").position.y, "Spell/charm separation")
	await _resize(PHONE, LEFT)
	await _large_cards()
	super._finger(Vector2(5, 145), true)
	_finger(_rect("cast/peek").get_center(), false)
	_check(host.touch_armed == "", "Cutout cannot start a tap")
	_finger(_rect("cast/flip").get_center(), true)
	host._touch_hold(0.5)
	var motion := InputEventMouseMotion.new()
	motion.device = InputEvent.DEVICE_ID_EMULATION
	motion.position = host.transform * _rect("cast/peek").get_center()
	host.handle_input(motion)
	await _frame()
	_check(host.touch_reading and not host.dragging and host.hover == "cast/peek", "Slide to read")
	_finger(_rect("cast/peek").get_center(), false)
	_check(host.touch_armed == "" and not game.peeked, "Reading cannot cast")
	await _tap("cast/flip")
	_check(host.touch_armed == "cast/flip" and game.charges.flip == 1, "First tap selects")
	var idle_mouse := InputEventMouseMotion.new()
	idle_mouse.position = Vector2(1580, 1)
	host.handle_input(idle_mouse)
	await _frame()
	_check(host.touch_armed == "cast/flip" and host.hover == "cast/flip", "Ignore idle mouse after touch")
	_check(_rect("touch_confirm").position.y > _rect("held/0").end.y, "Confirm separation")
	var confirm := _rect("touch_confirm").get_center()
	_finger(confirm, true)
	var cancelled := InputEventMouseButton.new()
	cancelled.device = InputEvent.DEVICE_ID_EMULATION
	cancelled.button_index = MOUSE_BUTTON_LEFT
	cancelled.position = host.transform * confirm
	cancelled.canceled = true
	host.handle_input(cancelled)
	_check(game.charges.flip == 1 and host.touch_armed == "cast/flip", "Cancelled press does not cast")
	_finger(_rect("touch_confirm").get_center(), true)
	await _resize(PHONE, RIGHT)
	_finger(_rect("touch_confirm").get_center(), false)
	_check(game.charges.flip == 1 and host.touch_armed == "cast/flip", "No cast across rotation")
	await _tap("touch_confirm")
	_check(game.charges.flip == 0 and game.mine[-1].neg, "Confirm on rotated screen")
	await _tap("cast/ward")
	await _tap("cast/ward")
	_check(game.warded and game.charges.ward == 0, "Double tap on rotated screen")
	game.phase = "shop"
	game.gold = 100
	game._stock()
	await _frame()
	_check(game.felt_at.size.x > 456 and _rect("buy/0").size.x > 94, "Wider market tiles")
	var reroll := _rect("reroll")
	var miss := Vector2(reroll.get_center().x, reroll.end.y + 9)
	_check(host._finger_hit(reroll.get_center()) == "reroll" and host._finger_hit(miss) != "reroll", "Reroll needs a direct tap")
	var price := int(game.shop_items[0].price)
	await _tap("buy/0")
	_check(game.gold == 100 and host.touch_armed == "buy/0", "Market selection")
	await _tap("touch_confirm")
	_check(game.gold == 100 - price, "Market purchase")
	for pair in [[Vector2(2340, 1080), Rect2(84, 0, 2256, 1080)], [Vector2(1280, 720), Rect2()], [Vector2(2400, 1080), Rect2(0, 0, 2304, 1032)]]:
		for capacity in [4, 3, 5]:
			await _hunt_and_packs(pair[0], pair[1], capacity)
	game.phase = "reward"
	game.offers = ["spell/echo", "charm/clover", "gold"]
	game.offer_at = game.clock - 2
	game.resume_to = "shop"
	game.pack_left = 0
	var before: int = game.gold
	await _frame()
	await _tap("offer/2")
	_check(game.gold == before and host.touch_armed == "offer/2", "Free reward previews before it is taken")
	var reward: int = game._reward_gold()
	await _tap("touch_confirm")
	_check(game.gold == before + reward and game.phase == "shop", "Claim one dealer reward")
	game.phase = "over"
	game.dealer = "queen"
	game.queen_phase = game.SHADOW_AT
	game.beaten = ["Sorrel"]
	await _frame()
	_check(_rect("record_all").size.y >= 36, "See more is a full touch button with one defeat")
	await _tap("record_all")
	_check(game.record_all and not _rect("again").has_area(), "Dealer list blocks Play Again")
	await _tap("record_all")
	for i in 31:
		game.beaten.append("Habetrot the Spinner, Crowned")
	game.phase = "won"
	await _frame()
	await _tap("record_all")
	await _tap("record_next")
	await _tap("record_next")
	_check(game.run_record.page == 2 and game.record_all, "Long record pages")
	await _tap("record_prev")
	await _tap("record_all")
	_check(game.phase == "won" and not game.record_all and _rect("keep").has_area(), "Return to victory")
	host.game = null
	host.menu = null
	game = null
	host.queue_free()
	await process_frame
	print("Mobile layout: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
