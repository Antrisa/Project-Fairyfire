extends SceneTree
## Run with --script res://tools/dev/shared_oaths_check.gd. No save reads or writes.
class OathGame extends "res://scripts/main.gd":
	func _apply_window() -> void: pass
	func _load_save() -> Dictionary: return {}
	func save_game() -> void: pass
	func _settings() -> ConfigFile: return ConfigFile.new()
	func _save_setting(_section: String, _key: String, _value) -> void: pass
	func sfx(_sound: String, _pitch: float = 1.0, _volume: float = 0.0) -> void: pass

var m := OathGame.new()
var h
var g
var checks := 0
var errors := 0


func _initialize() -> void:
	preload("res://scripts/splash.gd").shown = true
	# Profile fixtures begin at the title.
	# Keep the title audio out of this game-state test.
	node_added.connect(func(n):
		if n.scene_file_path == "res://opening/opening.tscn":
			n.autoplay = false)
	call_deferred("_run")


func expect(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error("%s   deck %s   selected %s" % [why, g.deck_sel, g.oath_sel])


func picker(profile: Dictionary) -> void:
	h.best = profile.duplicate(true)
	h.best["cards_hunt_told"] = 1
	h.best["cards_intro_told"] = 1
	h.menu.stack.clear()
	g._to_decks()
	g.hunt_story = -1


func _run() -> void:
	root.add_child(m)
	h = m.host
	m.music_director.on = false
	m.set_process(false)
	h.set_process(false)
	m.new_run()
	g = h.game
	g._opening_close()
	picker({})
	g._hunt_toggle()
	g._oath_step(1)
	expect(g._oath_open() == 0 and g.oath_sel == 0, "Classic only for a new save")
	g._deck_pick(1)
	expect(g.deck_sel == "fair" and g.phase == "decks", "Deck locks still apply")
	g._deck_go()
	expect(not g._hunt(), "First deal is still Classic")
	g._record_win()
	expect(g._oath_won("fair") == 0 and g._oath_open() == 1, "Classic grants Hunt")
	g._to_decks()
	g._deck_pick(1)
	expect(g.deck_sel == "unseelie" and g.oath_sel == 1, "Newly unlocked deck can play Hunt")
	picker({"cards_wins":1})
	expect(g._oath_open() == 1 and g._oath_won("fair") == -1, "Pre-Oath save keeps Hunt access")
	picker({"cards_wins":3, "cards_won_fair":1, "cards_oath_fair":2, "cards_oath_sel":3})
	g._deck_pick(2)
	expect(g.deck_sel == "seelie" and g.oath_sel == 3, "Try Oath 3 with a different deck")
	g._deck_pick(4)
	expect(g.deck_sel == "seelie" and g.oath_sel == 3, "Locked card cannot displace selection")
	g._oath_step(1)
	expect(g.oath_sel == 3 and g._oath_won("seelie") == -1, "No free progress")
	g._oath_step(-1)
	expect(g.oath_sel == 2, "Shared lower Oath is selectable")
	g._oath_step(1)
	g._hunt_toggle()
	expect(g.oath_sel == 0 and not h.best.has("cards_oath_hunt"), "Toggle cannot grant a Wild Hunt Deck win")
	g._hunt_toggle()
	expect(g.oath_sel == 3 and g._oath_open() == 3, "Toggle remembers the shared selection")
	g._deck_pick(2)
	expect(g.phase == "bet" and g.deck_id == "seelie" and g.oath == 3, "Second tap starts selected Oath")
	expect(g._oath(1) and g._oath(3) and not g._oath(4), "Cumulative rules follow the selected Oath")
	picker(h.best)
	expect(g.deck_sel == "seelie" and g.oath_sel == 3 and g._oath_open() == 3, "Retry on the new deck")
	g._deck_go()
	g._record_win()
	expect(g._oath_open() == 4 and g._oath_won("seelie") == 3 and g._oath_won("fair") == 2, "Only the winning deck sets a personal best")
	picker(h.best)
	g._deck_pick(0)
	g._oath_step(1)
	expect(g.deck_sel == "fair" and g.oath_sel == 4, "Seelie win advances Fair")
	g._hunt_toggle()
	g._deck_go()
	g._record_win()
	expect(g._oath_won("fair") == 2 and g._oath_open() == 4, "Classic cannot erase a personal best")
	# Older builds wrote a preference into the deck's win key.
	picker({"cards_wins":4, "cards_oath_hunt":5, "cards_oath_sel":6, "cards_oath_unknown":6})
	expect(g._oath_won("hunt") == -1 and g.oath_sel == 1, "Ignore unearned legacy preference and unrelated keys")
	g._deck_pick(4)
	g.oath_sel = 6
	g._deck_go()
	expect(g.oath == 1, "Launch is limited to earned levels")
	g._record_win()
	expect(g._oath_won("hunt") == 1 and g._oath_open() == 2, "First real win replaces the legacy preference")
	picker({"cards_wins":8, "cards_won_hunt":1, "cards_oath_hunt":4, "cards_oath_sel":2})
	g._hunt_toggle()
	g._hunt_toggle()
	expect(g.oath_sel == 2 and g._oath_open() == 5 and g._oath_won("hunt") == 4, "Preserve a real Wild Hunt Deck record")
	for id in g.DECKS:
		for level in g.OATHS.size():
			var top := mini(level + 1, g.OATHS.size() - 1)
			var profile := {"cards_wins":8, "cards_oath_sel":99}
			profile["cards_won_" + id] = 1
			profile["cards_oath_" + id] = level
			picker(profile)
			expect(g._oath_open() == top and g.oath_sel == top, "Shared limit from %s at %d" % [id, level])
			for i in range(1, g.DECKS.size() + 1):
				g._deck_pick(i % g.DECKS.size())
				expect(g.oath_sel == top and g.phase == "decks", "Selection survives each switch")
				expect(g._oath_won(g.deck_sel) == (level if id == g.deck_sel else -1), "Separate deck records")
	print("Shared Oaths ", checks, " checks, ", errors, " failures")
	for player in m.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	h.game = null
	g = null
	m.queue_free()
	for i in 5: await process_frame
	quit(1 if errors else 0)
