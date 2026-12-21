extends "res://tools/dev/turn_touch_check.gd"
# Drive the same emulated touch input as Android. All fixtures use a fresh host.
const Hud := preload("res://scripts/table_hud.gd")
var layouts := 0
var drops := 0


func _loadout() -> void:
	_deal()
	host._park()
	game.shuffle_at = -10.0
	game.af_kind = ""
	game.deck_id = "fair"
	game.spells = ["flip", "peek", "swap", "nudge"]
	game.max_spells = 4
	game.charges = {"flip": 1, "peek": 2, "swap": 3, "nudge": 1}
	game.held = [{"id": "crystal", "dark": false}, {"id": "banish", "dark": false}]
	game.oath = 1
	game.rounds_done = 4
	game.round_no = 5
	game.ride_left = 5
	game.ride_time = -10
	game.sell_what = ""
	game.armed = -1
	game.bin_hint_until = -1.0


func _layout() -> void:
	var panel: Rect2 = game.side_at
	var bin: Rect2 = game.trash_at
	var record := Hud.record_rect(panel)
	var first := _rect("held/0")
	var last := _rect("held/1")
	_check(bin == _rect("trash_help") and panel.grow(-8).encloses(bin), "Bin inside trim")
	_check(record.end.x < bin.position.x and panel.grow(-8).encloses(record), "Record inside trim")
	_check(first.size.x >= 55 and first.size.y >= 36 and not first.intersects(last), "Larger separate illustrations")
	_check(last.end.y < record.position.y and _rect("cast/nudge").end.y < first.position.y, "Charm clearance")
	_check(game.charm_area.encloses(first) and game.charm_area.encloses(last), "Charm row contains sockets")
	_check(_rect("touch_pause").end.x < 96 and host._finger_hit(Vector2(97, 12)) == "", "Horn opens Menu")
	_check(host._finger_hit(_rect("touch_pause").get_center()) == "touch_pause", "Menu response")
	_check(host._finger_hit(game._shoe_at()) == "deckview", "Shoe response")
	var access := 0
	for entry in host.hits:
		if entry[0] == "deckview" and entry[2]:
			access += 1
	_check(access == 1, "Duplicate shoe actions")
	layouts += 1


func _overlay() -> void:
	await _tap("deckview")
	_check(game.deck_view and not game.trash_at.has_area(), "Deck has live trash")
	_check(not _rect("held/0").has_area() and not _rect("trash_help").has_area(), "Deck exposes equipment")
	await _tap("touch_pause")
	_check(host.menu.active(), "Menu from deck")
	host.menu.cancel()
	host.menu.update(0.8)
	await _frame()
	var middle: Vector2 = game.felt_at.get_center()
	_finger(middle, true)
	_finger(middle, false)
	await _frame()
	_check(not game.deck_view and host.touch_armed == "", "Deck exit changed equipment")
	await _tap("trash_help")
	_check(game.show_bin_hint() and game.held.size() == 2 and game.patrons.size() == 5 and game.spells.size() == 4, "Tap on bin was destructive")
	game.clock += 3
	await _frame()
	_check(not game.show_bin_hint(), "Discard help stayed open")
	await _tap("held/0")
	_check(game.armed == 0 and game.held.size() == 2, "Crystal Dew should wait for a target card")
	await _tap("held/0")
	_check(game.armed == -1 and game.held.size() == 2, "Second tap cancels targeting")
	game.held[0].id = "seal_gold"
	await _frame()
	await _tap("held/0")
	_check(host.touch_armed == "held/0" and game.held.size() == 2, "Gold Seal should wait for Confirm")
	_check(not game.trash_at.has_area() and not _rect("trash_help").has_area(), "Bin stays active under Confirm")
	_check(_rect("touch_confirm").position.y > _rect("held/0").end.y, "Charm under Confirm")
	host._clear_touch_choice()
	game.held[0].id = "crystal"
	await _frame()


func _drag(id: String, point: Vector2, expected: bool) -> void:
	var original: Array = [game.patrons.duplicate(), game.spells.duplicate(), game.held.duplicate(true)]
	var before: int = game.gold
	_finger(_rect(id).get_center(), true)
	_move(point)
	_check(host.dragging and host.drag_id == id, "Cannot pick up " + id)
	await _frame()
	_check(Hud.over_bin(game.trash_at, host.pointer()) == expected, "Wrong visual bin state")
	_finger(point, false)
	await _frame()
	_check(game.gold == before, "A discard changed gold")
	var now: Array = [game.patrons, game.spells, game.held]
	var target := 0 if id.begins_with("seat/") else (1 if id.begins_with("cast/") else 2)
	for group in 3:
		if expected and target == group:
			_check(now[group].size() + 1 == original[group].size(), "Wrong number removed for " + id)
		else:
			_check(now[group] == original[group], "Near miss changed items for " + id)
	drops += 1


func _edges() -> void:
	var b: Rect2 = game.trash_at
	for id in ["seat/2", "cast/nudge", "held/1"]:
		for pt in [b.position + Vector2.ONE, b.end - Vector2.ONE,
				Vector2(b.position.x - 1, b.get_center().y), Vector2(b.get_center().x, b.position.y - 1),
				Vector2(b.end.x + 1, b.get_center().y), Vector2(b.get_center().x, b.end.y + 1)]:
			await _drag(id, pt, false)
		await _drag(id, b.get_center(), true)
		_loadout()
		await _frame()
	_finger(_rect("held/1").get_center(), true)
	_move(b.get_center())
	await _frame()
	var cancel := InputEventMouseButton.new()
	cancel.device = InputEvent.DEVICE_ID_EMULATION
	cancel.position = host.transform * b.get_center()
	cancel.button_index = MOUSE_BUTTON_LEFT
	cancel.pressed = false
	cancel.canceled = true
	host.handle_input(cancel)
	_check(game.held.size() == 2 and not host.dragging, "Canceled drag discarded a Charm")


func _market() -> void:
	game.phase = "shop"
	game.shop_items = [{"kind": "pack", "id": "mega_patron", "price": 10, "sold": false}]
	game._reserve_next()
	await _frame()
	_check(_rect("deckview").position.x > game.felt_at.end.x, "Market needs sidebar deck access")
	await _tap("deckview")
	_check(game.deck_view, "No Market deck")
	_finger(game.felt_at.get_center(), true)
	_finger(game.felt_at.get_center(), false)
	await _frame()
	await _tap("trash_help")
	_check(game.show_bin_hint() and game.phase == "shop" and game.gold == 20, "Market help changed transaction")
	await _tap("seat/1")
	_check(_rect("sell").has_area() and game.gold == 20, "Market sale needs a button")
	await _tap("sell")
	_check(game.gold > 20 and game.patrons.size() == 4, "Sell should still pay gold")


func _crowded() -> void:
	game.max_spells = 5
	game.spells.append("trim")
	game.charges.trim = 1
	game.deck_id = "hollow"
	game.patrons[2] = "bowerbird"
	game.held.append({"id": "false_trail", "dark": false})
	game.held.append({"id": "die", "dark": false})
	await _frame()
	for i in 4:
		var tile := _rect("held/%d" % i)
		_check(tile.size.x >= 30 and tile.size.y >= 30, "Shrunken Charm")
		_check(host._finger_hit(tile.get_center()) == "held/%d" % i, "Unreachable Charm")
		_check(tile.position.y > _rect("cast/trim").end.y and tile.end.y < game.trash_at.position.y, "Overlapping socket")
	game.held.append({"id": "seal_gold", "dark": true})
	await _frame()
	for i in 5:
		var tile := _rect("held/%d" % i)
		_check(game.charm_area.encloses(tile) and host._finger_hit(tile.get_center()) == "held/%d" % i, "Shadow Charm overlap")


func _run() -> void:
	if not InputMap.has_action("cancel"):
		InputMap.add_action("cancel")
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	host = preload("res://scripts/host.gd").new()
	host.adaptive = true
	root.add_child(host)
	host.start()
	host.set_process(false)
	game = host.game
	host.menu = preload("res://scripts/menus.gd").new(host, self)
	game._opening_close()
	host.move_child(host.top, -1)
	host.menu.stack.clear()
	host.touch = true
	host.mobile_type = preload("res://scripts/mobile_type.gd").new()
	game._fresh_run()
	game._begin_round()
	game.hunt_story = -1
	for lang in ["en", "es", "zh", "ko"]:
		Text.choose(lang)
		for spec in DEVICES:
			_loadout()
			await _resize(spec[0], spec[1])
			_layout()
			await _overlay()
			if spec[0] == DEVICES[0][0] or spec[1] == DEVICES[2][1]:
				await _edges()
				await _market()
				_loadout()
			await _crowded()
	Text.choose("en")
	host.game = null
	game = null
	host.queue_free()
	await process_frame
	print("Phone sidebar ", "FAIL" if failed else "PASS", "  layouts ", layouts, "  drop tests ", drops)
	quit(1 if failed else 0)
