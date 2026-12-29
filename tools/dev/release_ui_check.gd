extends "res://tools/dev/balance_check.gd"
# Run with graphics and --audio-driver Dummy. No loading or writing saves.
const Art = preload("res://scripts/card_readout.gd")
const Buttons = preload("res://art/arcade/controls/table_buttons.gd")
const OpeningScene = preload("res://opening/opening.tscn")

class TrimProbe:
	var strips: Array = []
	func draw_texture_rect_region(_sheet, dst: Rect2, src: Rect2) -> void:
		strips.append([dst, src])


func _trim() -> void:
	# Both pre-sized buttons and the two caps of the 112-unit Grimoire
	# button must put the heavier stripe on the middle of each side.
	for h in range(21, 57):
		for slice in [[447, 12], [535, 12], [0, 40], [929, 170]]:
			var probe := TrimProbe.new()
			Buttons._part(probe, Vector2(12, 7), slice[0], 20, slice[1], h)
			var next := 7.0
			var centered := false
			for pair in probe.strips:
				var dest: Rect2 = pair[0]
				var source: Rect2 = pair[1]
				_check(dest.position.y == next and dest.size.y > 0, "No seams in button trim")
				next = dest.end.y
				if source.position.y == 29 and source.size.y == 1:
					centered = is_equal_approx(dest.get_center().y, 7 + h * 0.5)
			_check(centered and next == h+7, "Centered trim at height %d" % h)


func _limits() -> void:
	_table()
	g.hidden = false
	g.flip_at = -100
	_check(not g._show_limits(), "Plain 21 keeps the old total")
	g.patrons = ["kelpie"]
	g.dealer = "moth_queen"
	_check(g._limit() == 23 and g._dealer_limit(true) == 22, "Different starting limits")
	g.theirs[1]["hk"] = "flame"
	g.hidden = true
	g.open_hand = false
	_check(g._dealer_limit() == 23 and g._dealer_limit(true) == 22, "No hidden Flame disclosure")
	_check(not g._limit_note(22, true).contains("FLAME"), "Tooltip does not leak the hidden card")
	g.hidden = false
	g.flip_at = g.clock
	_check(g._dealer_limit(true) == 22, "Keep the limit while the back is still showing")
	g.clock += g.TURN_OVER
	_check(g._dealer_limit(true) == 23, "Show revealed Flame")
	g.theirs[0]["hk"] = "flame"
	_check(g._dealer_limit(true) == 24, "Count each visible Flame")
	_check(g._limit_note(24, true) == "Limit 24 = 21 + 1 (The Moth Queen) + 2 (FLAME)", "Dealer sources")
	g.mine = [g._sample(10, 1), g._sample(10, 2), g._sample(3, 0)]
	_check(g._my_total() == 23 and g._outcome()[0] == "win", "Kelpie allows 23")
	g.patrons = []
	_check(g._limit() == 21 and g._outcome()[0] == "lose", "Normal 23 still busts")
	g.patrons = ["moth", "kelpie"]
	_check(g._limit() == 24, "Kelpie combines with Moth")
	_check(g._limit_note(24, false) == "Limit 24 = 21 + 2 (Kelpie) + 1 (Moth)", "Player sources")


func _terms() -> void:
	_table()
	g.oath = 1
	for table in range(1, Game.HUNT_LEN + 1):
		for dealer in ["sorrel", "huntress", "piper", "queen"]:
			for deal in [1, 3, 10, 17]:
				g.dealer = dealer
				g.round_no = table
				g.game_no = deal
				var stake: int = g._bets()[2]
				var low: int = g._bets()[0]
				var preview: Array = g._pursuit_terms()
				_check(preview[1] == "Win %d, she loses %d" % [2*low,5*low], "Base win values")
				_check(preview[2] == "Lose %d, she gains %d" % [stake,stake], "Whole stake, not bankroll")


func _faces() -> void:
	var op = OpeningScene.instantiate()
	op.autoplay = false
	op.load_art()
	_check(op.tex[10] == preload("res://art/arcade/title/fae_fool.png"), "Fae and Fool in the middle")
	_check(op.tex[10].get_size() == Vector2(60,84), "Twice the court dimensions")
	_check(not op.tex[10].get_image().has_mipmaps(), "Keep crisp pixels on the title")
	_check(op.tex[10] != Art.court_texture(11,3,false), "Special Jack stays on the title")
	var fan: Image = op.tex[9].get_image()
	var sheet: Image = preload("res://art/arcade/cards.png").get_image()
	var wanted := [sheet.get_region(Rect2i(0,0,30,42)), Art.court_texture(13,1,false).get_image(),
		Art.court_texture(12,2,false).get_image(), sheet.get_region(Rect2i(180,126,30,42)),
		sheet.get_region(Rect2i(0,336,30,42))]
	for i in wanted.size():
		_check(fan.get_region(Rect2i(30*i,0,30,42)).get_data() == wanted[i].get_data(), "Intro card %d" % i)
	_check(op.tex[9] == Art.opening_fan(), "Title texture reused")
	op.free()


func _initialize() -> void:
	host = Host.new()
	_trim()
	_limits()
	_terms()
	_faces()
	g = null
	host.free()
	print("Release UI ", checks, " checks ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
