extends SceneTree
## Run with --script res://tools/dev/first_hand_check.gd. No save reads or writes.
class LessonGame extends "res://scripts/main.gd":
	func _apply_window() -> void: pass
	func _load_save() -> Dictionary: return {}
	func save_game() -> void: pass
	func _settings() -> ConfigFile: return ConfigFile.new()
	func _save_setting(_section: String, _key: String, _value) -> void: pass
	func sfx(_sound: String, _pitch: float = 1.0, _volume: float = 0.0) -> void: pass

var m := LessonGame.new()
var h
var g
var checks := 0
var errors := 0
const KEY := "cards_first_hand"


func _initialize() -> void:
	preload("res://scripts/splash.gd").shown = true
	# These synthetic fresh profiles open a dozen titles in one frame.
	# Keep the title audio out of this game-state test.
	node_added.connect(func(n):
		if n.scene_file_path == "res://opening/opening.tscn":
			n.autoplay = false)
	call_deferred("_run")


func expect(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error("%s   phase %s   topic %s" % [why, g.phase, g.first_hand.topic()])


func start(profile: Dictionary = {}, oath := 0) -> void:
	h.best = profile.duplicate(true)
	m.saved_run = null
	h.menu.stack.clear()
	h.start("cards")
	g = h.game
	expect(g.phase == "title" and not g.first_hand.active(), "Silent title")
	expect(h.best.has(KEY) == profile.has(KEY), "Preview consumed first game")
	m.new_run()
	g._opening_close()
	g.hunt_story = -1
	g.deck_sel = "fair"
	g.oath_sel = oath
	g._deck_go()


func checkpoint() -> void:
	g.save_market()
	m.saved_run = h.best.glimmerjack_market.duplicate(true)
	h.best.erase("glimmerjack_market")
	m.continue_run()
	g = h.game
	expect(g.phase == "bet" and g.game_no == 1, "Continue should use the first bet checkpoint")


func tick(n := 120) -> void:
	for i in n:
		g.update(1.0 / 60.0)
		m.menu.update(1.0 / 60.0)


func advance() -> void:
	for i in 9:
		if not g.first_hand.active():
			break
		h.menu.key(KEY_SPACE)
	expect(not g.first_hand.active(), "Could not finish lesson")


# Only in this isolated test, replace the top cards to force rare scenarios.
func deal(a: int, b: int, x: int, y: int, choice := false) -> void:
	var last = g._card(abs(b), 1, b < 0)
	if choice:
		last.opts = [4, 6, 8]
	g.pile[-3] = g._card(7, 2)
	g.pile[-2] = last
	g.pile[-1] = g._card(a, 0)
	g.house[-2] = g._card(y, 1)
	g.house[-1] = g._card(x, 0)
	g.press("bet/1")
	tick()


func _run() -> void:
	root.add_child(m)
	h = m.host
	m.music_director.on = false
	m.set_process(false)
	h.set_process(false)
	start()
	expect(g.first_hand.topic() == "badge" and h.menu.top() == "lesson", "First real table")
	expect(not h.menu.pausing(), "Allow idle animations")
	expect(g.dealer == "sorrel" and not g.TRICK_SHORT.has("sorrel"), "Sorrel owns a non-borrowed power")
	expect(g._dealer_rule("sorrel", false) != "", "Ability missing")
	var state: int = g.rng.state
	var shoe: Array = g.pile.duplicate(true)
	h.menu.press("bet/2")
	h.menu.key(KEY_3)
	expect(g.phase == "bet" and g.first_hand.topic() == "badge", "Bet leaked through")
	var initial: String = g.first_hand.line(g)
	h.menu.press("lesson_badge")
	expect(g.first_hand.line(g) != initial and g.phase == "bet", "Inspect the badge")
	h.menu.key(KEY_RIGHT)
	expect(g.first_hand.topic() == "purse", "Next")
	h.menu.key(KEY_LEFT)
	expect(g.first_hand.topic() == "badge", "Back")
	h.menu.press("lesson_next")
	expect(state == g.rng.state and shoe == g.pile, "Speech changed the shuffle")
	h.menu.open("pause")
	expect(h.menu.top() == "pause" and h.menu.pausing(), "Pause over lesson")
	h.menu.close()
	expect(g.first_hand.topic() == "purse" and h.menu.top() == "lesson", "Resume")
	checkpoint()
	expect(g.first_hand.topic() == "purse", "Continue before bet")
	advance()
	expect(g.first_hand.waiting and not h.menu.active(), "Now choose a bet freely")
	checkpoint()
	expect(g.first_hand.waiting and not h.menu.active(), "Continue after Ready")
	deal(10, 6, 10, 9)
	expect(g._my_total() == 16 and g.phase == "turn", "16 should be playable")
	expect(g.first_hand.topic() == "cards" and g.open_hand and not g._face_down(1), "Real hole card")
	expect(g.first_hand.line(g).contains("16") and g.first_hand.line(g).contains("19"), "Live totals")
	expect(g.hidden and g.game_no == 1 and g.pile.size() == 50, "Open Hand only changes visibility")
	checkpoint()
	expect(g.first_hand.waiting, "Recalculate the hand on Continue")
	deal(9, 6, 9, 9)
	expect(g.first_hand.line(g).contains("15") and g.first_hand.line(g).contains("18"), "No stale totals")
	var copy: Array = g.mine.duplicate(true)
	var money: int = g.gold
	var before: Dictionary = g.charges.duplicate()
	for page in ["cards", "actions", "double", "spells", "patrons"]:
		expect(g.first_hand.topic() == page, "Expected " + page)
		h.menu.key(KEY_1)
		h.menu.press("cast/flip")
		h.menu.press("hit")
		h.menu.press("stand")
		tick(40)
		expect(g.first_hand.topic() == page and g.mine == copy and g.gold == money and g.charges == before, "Gameplay leaked")
		h.menu.press("lesson_next")
	expect(not h.menu.active() and g.patrons.is_empty() and not h.best.has(KEY), "Leave the live hand unchanged")
	expect(g._can_double(), "Double active")
	g.press("double")
	expect(g._my_total() == 22 and g.phase == "turn" and g.doubled, "Recoverable bust")
	g.press("cast/flip")
	expect(g._my_total() == 8 and g.charges.flip == 0, "Real spell after the lesson")
	g.press("stand")
	tick(360)
	expect(g.phase == "result" and g.gold == money - 4, "Actual doubled loss settles once")
	g._continue_result()
	expect(g.game_no == 2 and not g.open_hand and not g.first_hand.active(), "Return to normal play")
	deal(10, 6, 10, 9)
	expect(g.phase == "turn" and g._face_down(1) and not g.first_hand.active(), "Second hole card must be hidden")
	start()
	h.menu.cancel()
	expect(not h.best.has(KEY) and not g.first_hand.waiting, "Skip welcome")
	deal(10, 6, 10, 9)
	expect(g.open_hand and not h.menu.active(), "Skipping doesn't remove Sorrel's power")
	checkpoint()
	expect(not g.first_hand.waiting and not g.first_hand.active(), "Skip survives Continue")
	start()
	advance()
	deal(8, 8, 9, 9)
	expect(g.first_hand.pages.has("split") and g._can_split(), "Explain a legal split")
	h.menu.press("lesson_skip")
	expect(not g.first_hand.active() and not h.best.has(KEY), "Skip turn")
	g.press("split")
	expect(g.split_wait.size() == 1 and g.open_hand, "Same deal after the split")
	start()
	advance()
	deal(10, -6, 9, 8)
	expect(g._my_total() == 4 and g.first_hand.line(g).contains("4"), "Negative card total")
	advance()
	g.press("cast/flip")
	expect(g._my_total() == 16, "Flip a negative")
	start()
	advance()
	deal(10, 6, 1, 9)
	expect(g.phase == "insure" and g._face_down(1) and not g.open_hand and not h.menu.active(), "Insurance before Open Hand")
	g._insure(false)
	expect(g.open_hand and g.first_hand.topic() == "cards" and g.first_hand.line(g).contains("20"), "Show cards after insurance")
	start()
	advance()
	deal(10, 6, 9, 9, true)
	expect(not g.dice_wait.is_empty() and not h.menu.active(), "Choose a value before the lesson")
	g.dice_sel[0] = true
	g._dice_confirm()
	tick(45)
	expect(g._my_total() == 14 and g.first_hand.line(g).contains("14"), "Use chosen value")
	var outcomes := []
	for set_up in [[1, 10, 10, 8], [10, 6, 10, 1], [10, 1, 10, 1], [10, 7, 1, 10]]:
		start()
		advance()
		deal(set_up[0], set_up[1], set_up[2], set_up[3])
		if g.phase == "insure":
			expect(not g.open_hand and g._face_down(1), "No insurance spoiler")
			g._insure(true)
		tick(240)
		expect(g.phase == "result" and g.first_hand.topic() == "natural", "Automatic result")
		expect(not g.first_hand.pages.has("actions") and not g.first_hand.pages.has("double"), "No impossible actions")
		if not outcomes.has(g.first_hand.line(g)):
			outcomes.append(g.first_hand.line(g))
		var paid: int = g.gold
		var held: bool = not g.tally.is_empty()
		advance()
		if set_up[1] == 10:
			expect(held, "Payout waits for the end of the explanation")
		tick(360)
		expect(g.tally.is_empty(), "Payout resumes after the lesson")
		expect(g.gold == paid and g.phase == "result" and not h.menu.active(), "Natural pays only once")
	expect(outcomes.size() == 3, "Different win, loss and tie explanations")
	for profile in [{"cards_stats":{"runs":1}}, {"cards_tip_hit":1}, {"cards_wins":1}]:
		start(profile)
		expect(not g.first_hand.active() and not h.best.has(KEY), "Don't reteach existing players")
	start({"cards_wins":1}, 1)
	expect(g._hunt() and not g.first_hand.active() and h.best.has("cards_tip_pursuit"), "Keep the Hunt lesson")
	start()
	advance()
	g.dealer = "piper"
	deal(10, 6, 10, 9)
	expect(not g.open_hand and g._face_down(1) and not g.first_hand.active(), "Never show someone else's hole card")
	print("First hand ", checks, " checks, ", errors, " failures")
	for player in m.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	h.game = null
	g = null
	m.queue_free()
	for i in 5: await process_frame
	quit(1 if errors else 0)
