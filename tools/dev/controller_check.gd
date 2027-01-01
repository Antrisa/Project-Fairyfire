extends SceneTree
# Run with --audio-driver Dummy --resolution 1280x800 --script res://tools/dev/controller_check.gd
# All progress is in memory. A scene setup may seed a hand, never the next input or focus.
class TestGame extends "res://scripts/main.gd":
	func _load_save() -> Dictionary: return {}
	func save_game() -> void: pass
	func _settings() -> ConfigFile: return ConfigFile.new()
	func _save_setting(_section: String, _key: String, _value) -> void: pass
	func _apply_window() -> void: pass
	func quit_game() -> void: push_error("Unintended quit")

var m := TestGame.new()
var h
var g
var pad
var checks := 0
var failed := 0
var path := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and args[0].begins_with("--capture="):
		path = args[0].trim_prefix("--capture=")
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error("%s | screen=%s, focus=%s, phase=%s" % [what, pad.screen, pad.focus, h.game.phase])


func _draw() -> void:
	h.canvas.queue_redraw()
	h.top.queue_redraw()
	await process_frame
	await process_frame


func _shot(label: String) -> void:
	if path.is_empty():
		return
	await _draw()
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	print(label, " ", root.size, " viewport ", frame.get_size(), " logical ", h.view.size, " ", pad.screen, " ", pad.focus)
	frame.save_png(path + label + ".png")
	frame.resize(820, roundi(820.0 * frame.get_height() / frame.get_width()), Image.INTERPOLATE_LANCZOS)
	frame.save_png(path + label + "-s.png")


func _button(code: JoyButton, down: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.device = 4
	ev.button_index = code
	ev.pressed = down
	root.push_input(ev, true)


func _tap(code: JoyButton) -> void:
	_button(code, true)
	_button(code, false)


func _axis(axis: JoyAxis, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = 4
	ev.axis = axis
	ev.axis_value = value
	root.push_input(ev, true)


func _go(id: String) -> bool:
	if not pad.items.has(id):
		_check(false, "Cannot reach " + id + " from " + str(pad.order))
		return false
	for i in pad.order.size() + 1:
		if pad.focus == id and h.hover == id:
			_check(true, "Reachable control")
			return true
		_tap(JOY_BUTTON_RIGHT_SHOULDER)
	_check(false, "Cycle missed " + id)
	return false


func _pick(id: String) -> void:
	if _go(id):
		_tap(JOY_BUTTON_A)
	await _draw()


func _deal(hunt := false) -> void:
	h.best = {}
	h.start()
	g = h.game
	g.rng.seed = 10455
	g.oath = int(hunt)
	g._fresh_run()
	g._to_bet()
	g.af_kind = ""
	g.shift_done = true
	g.clock = 65
	g.enter_at = -10
	g.said_t = 0
	await _draw()


func _pair() -> void:
	await _deal()
	await _pick("bet/1")
	g.queue.clear()
	g.phase = "turn"
	g.mine = [g._sample(4, 0), g._sample(4, 1)]
	g.theirs = [g._sample(6, 2), g._sample(10, 3)]
	g.pile = [g._sample(3, 0), g._sample(7, 1)]
	await _draw()


func _run() -> void:
	seed(10455)
	preload("res://scripts/splash.gd").shown = true
	root.add_child(m)
	m.set_process(false)
	h = m.host
	g = h.game
	pad = h.pad
	h.set_process(false)
	h._process(0.03)
	await _draw()
	pad.release(h)
	_axis(JOY_AXIS_LEFT_X, 0.22)
	_check(not pad.active, "A resting stick must not take over")
	_tap(JOY_BUTTON_A)
	_check(pad.active, "Controller wakes from first action")
	h.menu.update(0.5)
	await _draw()
	_check(h.menu.title_menu() and pad.focus == "new", "A skips to New run")
	await _shot("title")
	_tap(JOY_BUTTON_DPAD_DOWN)
	_check(pad.focus == "settings", "D-pad down reaches Settings in the new row")
	_axis(JOY_AXIS_LEFT_X, -0.87)
	_check(pad.focus == "practice", "Stick left reaches How to play")
	_axis(JOY_AXIS_LEFT_X, 0.05)
	var progress: Dictionary = h.best.duplicate(true)
	_tap(JOY_BUTTON_A)
	await _draw()
	for page in 10:
		_check(h.menu.top() == "lesson" and pad.focus == "lesson_next", "Practice page %d" % (page+1))
		_tap(JOY_BUTTON_A)
		await _draw()
	_check(h.menu.title_menu() and pad.focus == "practice", "Finish returns to How to play")
	_check(h.best == progress and m.saved_run == null, "Replay keeps first-run help and scores")
	for id in ["settings", "credits", "quit", "quit"]:
		_tap(JOY_BUTTON_DPAD_RIGHT)
		_check(pad.focus == id, "Right stays on lower title row at " + id)
	for id in ["credits", "settings", "practice", "practice"]:
		_tap(JOY_BUTTON_DPAD_LEFT)
		_check(pad.focus == id, "Left stays on lower title row at " + id)
	_tap(JOY_BUTTON_DPAD_UP)
	_check(pad.focus == "new", "Up skips disabled Continue")
	_tap(JOY_BUTTON_DPAD_LEFT)
	_check(pad.focus == "new", "Left skips disabled Continue without changing rows")
	_tap(JOY_BUTTON_DPAD_RIGHT)
	_check(pad.focus == "grimoire", "Right reaches Grimoire from New run")
	_tap(JOY_BUTTON_DPAD_RIGHT)
	_check(pad.focus == "grimoire", "Right stops at the end of the top row")
	await _pick("credits")
	_check(h.menu.top() == "credits", "Credits still reachable beside Settings")
	_tap(JOY_BUTTON_B)
	await _draw()
	await _pick("settings")
	_check(h.menu.top() == "settings", "Settings")
	_check(not pad.items.has("scale_up"), "Disabled scale skipped in fullscreen")
	await _shot("settings")
	var original: String = h.Words.locale
	for code in ["es", "zh", "ko", "en"]:
		await _pick("language")
		_check(pad.focus == "locale/" + h.Words.locale, "Focus the current language")
		await _pick("locale/" + code)
		_check(h.Words.locale == code and pad.focus == "language", "Apply language and restore Settings focus")
	await _pick("language")
	_tap(JOY_BUTTON_B)
	await _draw()
	_check(h.menu.top() == "settings" and pad.focus == "language", "Back from language selection")
	h.Words.choose(original)
	await _pick("vol/master/5")
	_check(is_equal_approx(m.volumes.master, 0.5), "Settings volume")
	await _pick("music_toggle")
	_check(not m.music_director.on, "Music toggle")
	await _pick("music_toggle")
	await _pick("reset_save")
	_check(pad.focus == "no" and not pad.items.has("reset_save"), "Safe confirmation")
	_tap(JOY_BUTTON_A)
	await _draw()
	_check(h.menu.top() == "settings", "Cancel reset")
	_tap(JOY_BUTTON_B)
	await _draw()
	await _pick("credits")
	await _pick("credits_next")
	_check(h.menu.credits_page == 1, "Licences")
	await _pick("back")
	await _pick("quit")
	_check(pad.focus == "no", "Quit defaults to No")
	_tap(JOY_BUTTON_B)
	await _draw()
	_tap(JOY_BUTTON_Y)
	await _draw()
	_check(h.menu.top() == "controls" and pad.order == ["back"], "Help traps focus")
	await _shot("help")
	_tap(JOY_BUTTON_B)
	await _draw()
	await _pick("new")
	for i in g.INTRO_STORY.size():
		_check(g.hunt_story == i and pad.order == ["hunt_story"], "Story stays modal")
		await _pick("hunt_story")
	_check(pad.focus == "deck_go" and g.phase == "decks", "Deck picker")
	await _shot("decks")
	await _pick("book")
	_check(g.phase == "book", "Grimoire")
	_tap(JOY_BUTTON_DPAD_DOWN)
	_check(pad.focus.begins_with("book/"), "Grimoire entry can be inspected")
	await _shot("book")
	await _pick("book_leaf/1")
	_check(g.book_page == 1, "Next page")
	await _pick("book_tab/4")
	_check(g.book_tab == 4, "Dealers page")
	var original_found: int = g._book_found()
	var original_total: int = g._book_total()
	await _pick("book_tab/6")
	_check(g.book_tab == 6, "Awards page")
	_tap(JOY_BUTTON_DPAD_DOWN)
	_check(pad.focus.begins_with("book/award/"), "D-pad moves from the Awards tab to a badge")
	var last_awards: Dictionary = h.best.duplicate(true)
	for id in g.awards.Catalog.GOALS:
		_go("book/award/" + id)
		await _draw()
		_check(g.award_page.selected == id, "Read achievement with controller: " + id)
		_tap(JOY_BUTTON_A)
		_check(g.phase == "book" and g.book_tab == 6, "Inspecting a badge does not change pages")
	_check(h.best == last_awards, "Inspecting all badges gives no achievements")
	_check(g._book_found()==original_found and g._book_total()==original_total, "Achievement and collection counts stay separate")
	await _shot("awards")
	_tap(JOY_BUTTON_B)
	await _draw()
	_check(pad.focus == "book", "Grimoire returns to decks")
	await _pick("deck_go")
	_check(g.phase == "bet" and pad.focus == "lesson_next" and pad.items.has("lesson_badge"), "Meet Sorrel before the first bet")
	await _pick("lesson_next")
	_check(g.first_hand.topic() == "purse" and not pad.items.has("bet/0"), "Lesson traps focus")
	await _pick("lesson_back")
	_check(g.first_hand.topic() == "badge", "Review Sorrel's power")
	_tap(JOY_BUTTON_B)
	await _draw()
	_check(g.phase == "bet" and pad.focus == "bet/0", "First table")
	_tap(JOY_BUTTON_DPAD_RIGHT)
	_check(pad.focus == "bet/1", "Next bet")
	_tap(JOY_BUTTON_DPAD_LEFT)
	_tap(JOY_BUTTON_A)
	_tap(JOY_BUTTON_A)
	_check(g.phase == "deal" and g.stake == g._bets()[0], "One low bet, no input bleed")
	for i in 240:
		if g.phase not in ["deal", "dealer"]:
			break
		h._process(0.05)
	await _draw()
	_check(g.phase in ["turn", "insure", "result"], "Dealing progresses")
	await _pair()
	await _shot("turn")
	_tap(JOY_BUTTON_START)
	await _draw()
	_check(h.menu.top() == "pause" and pad.focus == "resume" and not pad.items.has("hit"), "Pause")
	await _shot("pause")
	var before := [g.rng.state, g.phase, g.mine.duplicate(true), g.theirs.duplicate(true), g.stake, g.gold]
	for exit_button in [JOY_BUTTON_B, JOY_BUTTON_START]:
		await _pick("practice")
		_check(h.menu.top() == "lesson", "Pause to practice")
		_tap(JOY_BUTTON_A)
		await _draw()
		_tap(exit_button)
		await _draw()
		_check(h.menu.top() == "pause" and pad.focus == "practice", "Leave replay to Pause")
		_check(before == [g.rng.state, g.phase, g.mine, g.theirs, g.stake, g.gold], "No hand or RNG changes")
	await _pick("settings")
	_tap(JOY_BUTTON_B)
	await _draw()
	_tap(JOY_BUTTON_START)
	await _draw()
	_check(not h.menu.active() and g.phase == "turn", "Resume from nested settings")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.91)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_check(pad.focus == "cast/flip", "Right trigger reaches spells")
	_tap(JOY_BUTTON_DPAD_DOWN)
	_check(pad.focus == "cast/peek", "Down to Peek")
	await _shot("spell")
	await _pick("cast/peek")
	_check(g.peeked and g.charges.peek == 0, "A casts Peek")
	await _pick("cast/flip")
	_check(g.mine.back().neg and g.charges.flip == 0, "A casts Flip")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.89)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_check(pad.focus == "hit", "Left trigger returns to actions")
	await _pick("deckview")
	_check(g.deck_view and pad.items.is_empty(), "Deck overlay blocks activation")
	await _shot("deckview")
	_tap(JOY_BUTTON_B)
	await _draw()
	_check(not g.deck_view and pad.focus == "deckview", "Deck overlay closes")
	await _pick("hit")
	_check(g.mine.size() == 3, "Hit")
	await _pick("stand")
	_check(g.phase == "dealer", "End turn")
	await _pair()
	await _pick("split")
	_check(g.split_wait.size() == 1, "Split")
	await _pair()
	await _pick("double")
	_check(g.doubled and g.mine.size() == 3, "Double")
	await _deal(true)
	await _pick("bet/2")
	_check(g.stake == 3 and g.pursuit_unit == 1, "Hunt Pursuit")
	await _inventory()
	await _targets()
	await _flow()
	await _extras()
	print("Controller checks: ", "PASS" if failed == 0 else "FAIL", " (", checks, " checks, ", failed, " failures)")
	paused = true
	for player in m.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	# Fixed-fps tests can run faster than the mixer. Let the audio thread release the voices.
	var drain_until := Time.get_ticks_msec() + 250
	while Time.get_ticks_msec() < drain_until:
		OS.delay_msec(4)
		await process_frame
	g = null
	h.game = null
	m.queue_free()
	await process_frame
	await process_frame
	quit(0 if failed == 0 else 1)


func _inventory() -> void:
	await _deal()
	g.phase = "shop"
	g._reserve_next()
	g._stock()
	g.shop_items[0] = {"kind": "patron", "id": "magpie", "price": 6, "sold": false}
	var was: int = g.gold
	await _draw()
	await _shot("shop")
	await _pick("buy/0")
	_check(g.patrons.has("magpie") and g.gold == was - 6, "One purchase")
	g.patrons = ["magpie", "moonhare", "bee"]
	await _draw()
	_go("seat/1")
	_tap(JOY_BUTTON_X)
	await _draw()
	_check(h.menu.top() == "manage" and pad.focus == "back", "Manage opens safely")
	await _shot("manage")
	await _pick("item_left")
	_check(g.patrons == ["moonhare", "magpie", "bee"] and pad.focus == "seat/0", "Reorder left")
	_tap(JOY_BUTTON_X)
	await _draw()
	_check(not pad.items.has("item_left"), "First Patron cannot move further left")
	await _pick("item_right")
	_check(g.patrons == ["magpie", "moonhare", "bee"], "Reorder right")
	_tap(JOY_BUTTON_X)
	await _draw()
	await _pick("item_discard")
	_check(pad.focus == "no", "No automatic discard")
	_tap(JOY_BUTTON_B)
	await _draw()
	_check(g.patrons.size() == 3, "Cancel discard")
	_go("seat/2")
	_tap(JOY_BUTTON_X)
	await _draw()
	await _pick("item_discard")
	await _pick("yes")
	_check(g.patrons == ["magpie", "moonhare"], "Discard only the chosen Patron")
	g.patrons = ["magpie"]
	g.seats = 1
	g.resume_to = "shop"
	g._open_pack("patron")
	g.pack_choices = ["patron/bee", "patron/mouse", "patron/firefly"]
	await _draw()
	_tap(JOY_BUTTON_A)
	_check(g.phase == "pack" and not pad.items.has("skip"), "Pack cannot be skipped before reveal")
	g.pack_at = g.clock - 4
	await _draw()
	await _pick("pack/0")
	_check(g.patrons == ["magpie"] and g.phase == "pack", "Full pack choices stay read-only")
	await _pick("seat/0")
	_check(g.sell_what == "seat/0" and pad.focus == "sell", "Pack sale review")
	await _shot("pack")
	_tap(JOY_BUTTON_B)
	await _draw()
	_check(g.sell_what == "" and pad.focus == "seat/0" and g.patrons.size() == 1, "Cancel sale")
	_tap(JOY_BUTTON_X)
	await _draw()
	await _pick("item_sell")
	await _pick("sell")
	await _pick("pack/2")
	_check(g.phase == "shop" and g.patrons == ["firefly"], "Sell then keep in Patron pack")
	g.spells = ["flip", "peek"]
	g.max_spells = 2
	g._open_pack("spell")
	g.pack_at = g.clock - 4
	g.pack_choices = ["spell/trim", "spell/ward", "spell/redraw"]
	await _draw()
	await _pick("cast/flip")
	await _pick("sell")
	await _pick("pack/1")
	_check(g.spells == ["peek", "ward"] and g.phase == "shop", "Sell then keep in spell pack")
	_go("cast/ward")
	_tap(JOY_BUTTON_X)
	await _draw()
	await _pick("item_discard")
	await _pick("yes")
	_check(g.spells == ["peek"], "Discard spell")
	g.max_spells = 1
	g._gain_spell("trim")
	await _draw()
	_check(pad.focus == "swap/0" and not pad.items.has("cast/peek"), "Replacement modal")
	await _pick("swap/0")
	_check(g.spells == ["trim"], "Replace spell")


func _targets() -> void:
	await _pair()
	g.held = [{"id": "shadow", "dark": false}]
	await _draw()
	await _pick("held/0")
	_check(g.armed == 0 and pad.items.size() == 2 and pad.items.has("hand/0"), "Charm limits focus to hand")
	await _shot("target")
	_tap(JOY_BUTTON_B)
	await _draw()
	_check(g.armed < 0 and g.held.size() == 1, "Cancel targeting")
	await _pick("held/0")
	await _pick("hand/1")
	_check(g.mine[1].neg and g.held.is_empty(), "Apply charm to second card")
	await _pair()
	g.mine = [g._card(4, 0), g._card(4, 1, true)]
	g.mine[1].ember = 2
	g.mine[1].rainbow = true
	g.held = [{"id":"silver","dark":false}]
	await _draw()
	await _pick("held/0")
	await _pick("hand/1")
	_check(pad.screen == "menu/confirm" and pad.focus == "no", "Trade opens on Cancel")
	_tap(JOY_BUTTON_B)
	await _draw()
	_check(g.mine[1].ember == 2 and g.held.size() == 1, "Back keeps the old finish")
	await _pick("hand/1")
	await _pick("yes")
	_check(g.held.is_empty() and g.mine[1].get("silver",false) and not g.mine[1].has("ember") and g.mine[1].rainbow and g.mine[1].neg, "Replace on Deck keeps Rainbow and Shadow")
	await _pair()
	g.spells.append("swap")
	g.charges.swap = 1
	g.hidden = true
	g.glam_extra = [g._sample(5, 0)]
	g.glam_extra[0].id = 999
	await _draw()
	await _pick("cast/swap")
	_check(pad.items.size() == 2 and pad.items.has("glam/0"), "Switch targets only")
	_tap(JOY_BUTTON_B)
	await _draw()
	_check(not g.switch_pick and g.charges.swap == 1, "Cancel Switch")
	await _pick("cast/swap")
	await _pick("glam/1")
	_check(g.mine.back().id == 999 and not g.switch_pick, "Select alternate card")
	await _pair()
	var die := {"d1": 2, "d2": 4}
	g.dice_wait = [die]
	g.dice_t = 2.0
	await _draw()
	_check(pad.items.size() == 2 and not pad.items.has("die_ok"), "Dice require selection")
	await _pick("die/0")
	await _pick("die/1")
	await _shot("dice")
	await _pick("die_ok")
	_check(die.get("pick", 0) == 6 and g.dice_wait.is_empty(), "Confirm dice")
	var evens := {"opts": [2, 4, 6], "neg": false}
	g.dice_wait = [evens]
	g.dice_sel = [false, false, false]
	await _draw()
	await _pick("die/1")
	await _pick("die/2")
	await _pick("die_ok")
	_check(evens.get("pick", 0) == 6, "Only one number accepted")
	await _pair()
	g.phase = "insure"
	await _draw()
	_check(pad.focus == "insure/0", "Insurance safe default")
	await _shot("insure")
	await _pick("insure/0")
	_check(g.phase != "insure", "Decline insurance")
	await _deal()
	g.held = [{"id": "gilt", "dark": false}]
	await _draw()
	await _pick("held/0")
	_check(pad.focus.begins_with("pick/") and g.phase == "pick", "Pick from deck")
	await _pick("pick/0")
	_check(g.phase == "bet", "Pick completes")
	g.held = [{"id": "seal_shadow", "dark": false}]
	await _draw()
	await _pick("held/0")
	_check(g.phase == "pickdark", "Shadow seal")
	await _pick("cast/peek")
	_check(g.dark.has("spell/peek"), "Darken a spell")
	g.held = [{"id": "seal_red", "dark": false}]
	await _draw()
	await _pick("held/0")
	_check(g.phase == "pickspell" and pad.items.has("seal_card"), "Seal modal")
	await _pick("seal/0")
	_check(g.phase == "bet", "Seal completes")


func _flow() -> void:
	await _deal(true)
	_go("route/2")
	await _shot("crystal")
	_check(g.waymarks.inspecting(g, h.pointer()), "Crystal tooltip")
	g.phase = "result"
	await _draw()
	_check(pad.focus == "next", "Result focus")
	await _pick("route/1")
	_check(g.phase == "result", "Inspecting does not skip result")
	await _pick("next")
	_check(g.phase == "bet", "Continue hand")
	g._offer_rewards()
	g.offer_at = g.clock - 2
	await _draw()
	_check(pad.focus == "offer/0", "Dealer reward")
	await _pick("offer/2")
	_check(g.phase != "reward", "Take gold reward")
	await _deal()
	g.phase = "over"
	await _draw()
	_check(pad.focus == "again" and pad.items.has("leave"), "End of run")
	await _pick("again")
	_check(g.phase == "decks", "Play again")
	g.hunt_story = -1
	h.best.cards_wins = 1
	h.best.cards_hunt_told = 1
	await _draw()
	await _pick("hunt_toggle")
	_check(g.oath_sel == 1, "Hunt enabled via controller")
	await _pick("deck_go")
	_check(g._hunt() and g.phase == "bet", "Hunt starts")
	await _shot("hunt")
	_button(JOY_BUTTON_DPAD_RIGHT, true)
	pad.tick(h, 0.42)
	_check(pad.focus == "bet/2", "D-pad hold repeat")
	_button(JOY_BUTTON_DPAD_RIGHT, false)
	_tap(JOY_BUTTON_LEFT_SHOULDER)
	pad.tick(h, 0.42)
	_check(pad.focus == "bet/1", "Release stops repeat")
	_axis(JOY_AXIS_LEFT_X, -0.77)
	h._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	pad.tick(h, 0.5)
	_check(pad.focus == "bet/0", "Focus loss clears motion")
	var mouse := InputEventMouseMotion.new()
	mouse.relative = Vector2(6, 0)
	mouse.position = pad.items["bet/2"].get_center()
	root.push_input(mouse, true)
	_check(not pad.active, "Mouse takes over")
	_tap(JOY_BUTTON_DPAD_RIGHT)
	_check(pad.active and not h.touch, "D-pad recovers")
	_tap(JOY_BUTTON_START)
	await _draw()
	await _pick("leave")
	h._process(0.50)
	await _draw()
	_check(m.saved_run != null and pad.focus == "continue", "Save and leave")
	await _shot("continue")
	await _pick("continue")
	g = h.game
	_check(g.phase == "bet" and g._hunt(), "Resume saved Hunt")


func _extras() -> void:
	await _deal()
	g.wagers = ["court", "pair"]
	await _draw()
	await _pick("wager/court")
	_check(g.wager_on == "court", "Add a side bet")
	await _pick("wager/pair")
	_check(g.wager_on == "pair", "Only one wager")
	await _pick("wager/pair")
	_check(g.wager_on == "", "Remove wager")
	_go("chips_tip")
	_tap(JOY_BUTTON_B)
	_check(pad.focus == "bet/0" and not h.menu.active(), "Return from inspection")
	g.dealer = "moth_queen"
	await _draw()
	var powers: Array = pad.order.filter(func(key): return key.begins_with("power/"))
	_check(powers.size() == 1, "Dealer rule is readable")
	if powers.size() == 1:
		_go(powers[0])
		await _draw()
		_check(not g.tip.is_empty(), "Dealer rule description")
		await _shot("power")
		_tap(JOY_BUTTON_B)
	g.phase = "sweep"
	await _draw()
	_check(pad.focus == "sweep/0", "Choose sweep pack")
	await _pick("sweep/1")
	_check(g.phase == "pack" and g.pack_kind.ends_with("patron"), "Sweep opens Patron pack")
	await _pick("pack_reveal")
	_check(not g._pack_revealing() and not pad.items.has("skip"), "Reveal never discards the pack")
	g.clock += 0.5
	await _draw()
	await _pick("skip")
	_check(g.phase != "pack", "Skip a pack")
	await _deal(true)
	g.round_no = 3
	g.rounds_done = 2
	g.boss = "mid"
	g.dealer_stack = 0
	g.gold = 200
	g.phase = "result"
	g._continue_result()
	await _draw()
	for page in g.RIDER_STORY.size():
		_check(g.hunt_story == page and pad.order == ["hunt_story"], "Only Sorrel has focus")
		await _pick("hunt_story")
	_check(pad.focus == "sweep/0", "Return to pack selection")
	await _pick("sweep/0")
	g.pack_at = g.clock - 3
	await _draw()
	await _pick("pack/0")
	_check(g.held.size() == 1 and g.held[0].id == "false_trail" and g.ride_left == 24, "Take False Trail with A")
	g._leave_shop()
	g.af_kind = ""
	g.enter_at = -10
	g.ride_left = 6
	await _draw()
	_check(g.waymarks.chase_shown(g), "Track the riders on controller")
	await _pick("held/0")
	_check(g.ride_left == 14 and g.trail_spent and g.held.is_empty(), "Play False Trail with A")
	await _deal()
	g.phase = "won"
	for i in 14:
		g.beaten.append("The Thorn Queen")
	await _draw()
	_check(pad.focus == "keep", "Free Play is available")
	await _pick("record_all")
	_check(pad.order == ["record_all"] and g.record_all, "Run list is modal")
	_tap(JOY_BUTTON_B)
	await _draw()
	_check(not g.record_all and pad.focus == "record_all", "Return to results")
	for i in 15:
		g.beaten.append("The Moth Queen")
	await _draw()
	await _pick("record_all")
	await _pick("record_next")
	await _pick("record_next")
	_check(g.record_all and g.run_record.page == 2, "Pad reaches final dealer")
	await _pick("record_prev")
	_check(g.run_record.page == 1, "Pad turns pages back")
	_tap(JOY_BUTTON_B)
	await _draw()
	_check(not g.record_all and pad.focus == "record_all", "Close pagination with B")
	await _pick("keep")
	_check(g.phase == "shop", "Continue after winning")
	var was: int = g.gold
	await _pick("reroll")
	_check(g.gold < was, "Reroll market")
	_tap(JOY_BUTTON_START)
	await _draw()
	await _pick("quit_run")
	_check(pad.focus == "no", "Quit run defaults to No")
	_tap(JOY_BUTTON_B)
	await _draw()
	await _pick("resume")
	await _deal()
	h._pad_connection(4, false)
	_check(pad.active == (not Input.get_connected_joypads().is_empty()), "Disconnect returns control")
	h._pad_connection(4, true)
	_check(pad.active and pad.focus == h.hover, "Connect without a first press")
	var key := InputEventKey.new()
	key.keycode = KEY_M
	key.pressed = true
	root.push_input(key, true)
	_check(not pad.active and not m.music_director.on, "Keyboard hotkey restores desktop hints")
	_tap(JOY_BUTTON_Y)
	await _draw()
	_check(pad.active and h.menu.top() == "controls", "Help restores controller input")
	await _pick("back")
	_check(pad.focus == "bet/0", "Resume original focus")
