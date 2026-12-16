extends "res://tools/dev/mobile_layout_check.gd"
# Exercise the actual mobile controls. No persistent game data.
const Loc = preload("res://scripts/words.gd")
func _run() -> void:
	if not InputMap.has_action("cancel"): InputMap.add_action("cancel")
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
	for lang in ["en", "es", "zh", "ko"]:
		Loc.choose(lang)
		for phone in [[PHONE, CAMERA], [Vector2(1280,720),Rect2()]]:
			host._fit_window(phone[0],phone[1])
			game.oath = 1
			game._fresh_run()
			game.clock = 90.0
			game.hunt_story = -1
			game.enter_at = -10
			game.af_kind = ""
			game.said_t = 0.0
			game.rounds_done = 2
			game.round_no = 3
			game.boss = "mid"
			game.dealer_stack = 0
			game.gold = 200
			game.phase = "result"
			host.best.erase(game.RIDER_KEY)
			game._continue_result()
			await _frame()
			var next_tip := _rect("hunt_story")
			for page in game.RIDER_STORY.size():
				_check(game.hunt_story == page and next_tip.has_area() and _rect("hunt_story") == next_tip, "Stable story button")
				_check(not _rect("sweep/0").has_area(), "Reward blocked while Sorrel speaks")
				await _tap("hunt_story")
			_check(not game._rider_lesson() and _rect("sweep/0").has_area(), "Offer appears after the last page")
			game.press("sweep/0")
			game.pack_at = game.clock - 4.0
			await _frame()
			_check(game.pack_choices[0] == "charm/false_trail", "Visible in Charm pack")
			await _tap("pack/0")
			_check(host.touch_armed == "pack/0", "Select charm before accepting")
			await _tap("touch_confirm")
			_check(game.held.size()==1 and game.phase=="shop" and game.ride_left == 24, "Take False Trail")
			game._leave_shop()
			game._to_bet()
			game.shift_done = true
			game.af_kind = ""
			game.enter_at = -10
			game.said_t = 0.0
			game.mine.clear()
			game.hunt_story = -1
			game.ride_left = 7
			await _frame()
			await _tap("held/0")
			_check(game.ride_left == 7 and game.held.size() == 1 and host.touch_armed=="", "Do not waste it early")
			game.ride_left = 6
			await _frame()
			await _tap("held/0")
			_check(game.ride_left == 6 and host.touch_armed == "held/0", "Inspect on first tap")
			_check(_rect("touch_confirm").has_area() and _rect("touch_pause").has_area(), "Confirm and menu still reachable")
			await _tap("touch_confirm" if phone[0]==PHONE else "held/0")
			_check(game.ride_left == 14 and game.held.is_empty() and game.trail_spent and game.phase == "bet", "Confirm or double-tap spends exactly once")
			_check(game.ride_gain==8 and game.ride_from==6 and game.game_no==1,"Move the riders without playing a deal")
			print("Trail touch ",lang," ",phone[0]," ",game.ride_left)
	Loc.choose("en")
	host.free()
	print("Hunt touch: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
