extends "res://tools/dev/mobile_layout_check.gd"
# Run with graphics enabled, a fresh user folder and --audio-driver Dummy.
# Each gesture goes through the normal emulated finger path in host.gd.
const Text := preload("res://scripts/words.gd")
const IDS := ["hit", "stand", "double", "split"]
const DEVICES := [
	[Vector2(1280, 720), Rect2()],
	[Vector2(1600, 720), Rect2()],
	[PHONE, Rect2(83, 0, 2257, 1080)],
	[PHONE, Rect2(0, 0, 2257, 1080)],
	[PHONE, LEFT],
	[Vector2(1440, 1080), Rect2()],
	[Vector2(2520, 1080), Rect2()],
	[Vector2(2960, 1440), Rect2(108, 0, 2852, 1364)],
]
var empty_taps := 0
var direct_taps := 0
var probes := 0


func _deal() -> void:
	game.phase = "turn"
	game.dealer = "sorrel"
	game.stake = 2
	game.gold = 20
	game.pile = [game._sample(4, 0), game._sample(3, 1), game._sample(2, 0)]
	game.mine = [game._sample(7, 0), game._sample(7, 2)]
	game.theirs = [game._sample(6, 2), game._sample(9, 1)]
	game.doubled = false
	game.hidden = true
	game.born.clear()
	game.queue.clear()
	game.split_wait.clear()
	game.split_done.clear()
	game.inspecting_patron = -1
	game.said_t = 0
	game.message = ""
	game.shift_done = true
	game.enter_at = -10
	game.patrons = ["clurichaun", "gancanagh", "knocker", "harper", "moonhare"]
	game.clock += 3
	host._clear_touch_choice()


func _move(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.device = InputEvent.DEVICE_ID_EMULATION
	m.position = host.transform * at
	host.handle_input(m)


func _untouched(message: String) -> void:
	_check(game.phase == "turn" and game.mine.size() == 2 and game.stake == 2 and game.gold == 20 and game.split_wait.is_empty() and game.inspecting_patron == -1, message)


func _boundaries() -> void:
	var last := _rect("hit")
	_check(last.size == Vector2(52, 44), "Hit size")
	for id in ["stand", "double", "split", "seat/0"]:
		var next := _rect(id)
		_check(next.position.x - last.end.x == 7, "Uneven gap before " + id)
		for x in range(int(last.end.x), int(next.position.x)):
			for offset in [0.5, 22.0, 43.5]:
				var p := Vector2(x + 0.5, last.position.y + offset)
				_check(host._finger_hit(p) == "", "Gap redirects to " + host._finger_hit(p))
				_finger(p, true)
				_finger(p, false)
				_untouched("Tap in gap before " + id)
				empty_taps += 1
		last = next
	for id in IDS:
		var b := _rect(id)
		for p in [b.position + Vector2.ONE * 0.25, b.get_center(), b.end - Vector2.ONE * 0.25]:
			_check(host._finger_hit(p) == id, "Wrong button under finger " + id)
			probes += 1
		var center := b.get_center()
		_finger(center, true)
		host._touch_hold(0.4)
		_check(host.touch_reading and host.hover == id, "Hold " + id)
		_finger(center, false)
		_untouched("Hold activated " + id)
		_finger(center, true)
		var other := _rect("stand" if id != "stand" else "hit").get_center()
		_move(other)
		_finger(other, false)
		_untouched("Cross-button slide " + id)


func _actions() -> void:
	for id in IDS:
		_deal()
		await _frame()
		await _tap(id)
		match id:
			"hit":
				_check(game.phase == "turn" and game.mine.size() == 3 and game._my_total() == 16 and game.stake == 2, "Single Hit")
			"stand":
				_check(game.phase == "dealer" and game.queue.size() == 1 and game.mine.size() == 2, "Single End turn")
			"double":
				_check(game.phase == "turn" and game.doubled and game.stake == 4 and game.mine.size() == 3, "Single Double")
				for disabled in ["hit", "double", "split"]:
					await _tap(disabled)
					_check(game.stake == 4 and game.mine.size() == 3 and game.phase == "turn", "Disabled " + disabled)
			"split":
				_check(game.phase == "turn" and game.split_wait.size() == 1 and game.mine.size() == 2, "Single Split")
		direct_taps += 1


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	host = preload("res://scripts/host.gd").new()
	host.adaptive = true
	root.add_child(host)
	host.start()
	host.set_process(false)
	game = host.game
	game._opening_close()
	game._fresh_run()
	game._begin_round()
	game.hunt_story = -1
	host.touch = true
	for code in ["en", "es", "zh", "ko"]:
		Text.choose(code)
		for spec in DEVICES:
			_deal()
			await _resize(spec[0], spec[1])
			_boundaries()
			await _actions()
	Text.choose("en")
	_deal()
	await _resize(PHONE, LEFT)
	_finger(_rect("stand").get_center(), true)
	await _resize(PHONE, RIGHT)
	_finger(_rect("stand").get_center(), false)
	_untouched("Rotation ended the turn")
	await _tap("seat/0")
	_check(game.inspecting_patron == 0, "Tap first Patron")
	await _tap("seat/0")
	_untouched("Close first Patron")
	_finger(_rect("seat/0").get_center(), true)
	var dest := _rect("seat/2").get_center()
	_move(dest)
	_finger(dest, false)
	_check(game.patrons[2] == "clurichaun", "Drag first Patron")
	for n in [0, 1, 4, 5, 6, 8]:
		game.patrons = ["harper", "moonhare", "knocker", "moth", "echo", "spider", "magpie", "jay"].slice(0, n)
		await _frame()
		_check(game.seat_row.position.x >= _rect("split").end.x + 7, "Full bar overlaps Split")
	host.touch = false
	await _frame()
	_check(_rect("hit").size == Vector2(40, 20) and _rect("stand").position.x - _rect("hit").end.x == 3, "Mouse controls changed")
	host.game = null
	game = null
	host.queue_free()
	await process_frame
	print("Turn controls ", "FAIL" if failed else "PASS", "  gap taps ", empty_taps, "  point checks ", probes, "  actions ", direct_taps)
	quit(1 if failed else 0)
