extends "res://tools/dev/mobile_controls.gd"
# Run with a rendering driver, --audio-driver Dummy --fixed-fps 60
# --script res://tools/dev/mobile_layout_check.gd. Like mobile_controls, no save I/O.
const Layout = preload("res://scripts/mobile_layout.gd")
const PHONE := Vector2(2340, 1080)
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


func _run() -> void:
	if not InputMap.has_action("cancel"):
		InputMap.add_action("cancel")
	_geometry(PHONE, Rect2(), Vector2(780, 360))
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
	await _resize(PHONE, LEFT)
	_check(host.touch and _menu_rect("new").size.y >= 40, "Touch title")
	saved_run = {}
	await _frame()
	_check(_menu_rect("continue").size.y >= 36 and _menu_rect("credits").end.y <= 340, "Saved title")
	await _menu_tap("settings")
	_check(_menu_rect("back").has_area() and not _menu_rect("windowed").has_area(), "Phone settings")
	await _menu_tap("back")
	saved_run = null
	await _menu_tap("new")
	_check(game.phase == "decks" and game.hunt_story == 0, "Menu opens tutorial")
	for pages in [game.INTRO_STORY, game.HUNT_STORY]:
		if pages == game.HUNT_STORY:
			game._story_open(pages, game.HUNT_STORY_FACES, "cards_hunt_told", "On to the Hunt")
			await _frame()
		var next := _rect("hunt_story")
		_check(next.size.y >= 38 and host.view.encloses(next), "Tutorial button")
		for i in pages.size():
			_check(next == _rect("hunt_story") and game.hunt_story == i, "Stable tutorial page %d" % i)
			await _tap("hunt_story")
		_check(game.hunt_story == -1, "Finishes tutorial")
	_check(_rect("deck_go").has_area(), "Deck screen after tutorial")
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
	var price := int(game.shop_items[0].price)
	await _tap("buy/0")
	_check(game.gold == 100 and host.touch_armed == "buy/0", "Market selection")
	await _tap("touch_confirm")
	_check(game.gold == 100 - price, "Market purchase")
	host.game = null
	host.menu = null
	game = null
	host.queue_free()
	await process_frame
	print("Mobile layout: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
