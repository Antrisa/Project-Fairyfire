extends RefCounted
## Sorrel teaches the first real Classic deal. The existing menus take input
## while she talks. Never put a tutorial hand or a bonus item in the save.
const Words := preload("res://scripts/words.gd")
const KEY := "cards_first_hand"
const REPLAY := ["basics", "badge", "purse", "bet", "cards", "actions", "double", "split", "spells", "patrons"]
const WELCOME := ["badge", "purse", "bet"]
const TURN := ["cards", "actions", "double", "spells", "patrons"]
const NATURAL := ["natural", "next_hand", "spells", "patrons"]
const GOLD := Color("#ffdb82")
const MINT := Color("#93f4d4")
const INK := Color("#251632")
const NIGHT := Color("#1c1231")
const PAPER := Color("#fff3d6")
var pages: Array = []
var index := 0
var since := -1.0
var waiting := false
var panel := Rect2()
var lit: Array[Rect2] = []
var read_badge := false
var sample := Rect2()
var text_rect := Rect2()


func active() -> bool:
	return not pages.is_empty()


func topic() -> String:
	return str(pages[index]) if active() else ""


# Only a real choice of a first deck arms this. The title scene creates a
# throwaway Sorrel behind the scenes. Continue and the Hunt have their own paths.
func request(g) -> void:
	pages = []
	waiting = false
	read_badge = false
	g.host.best.erase(KEY)
	if g.oath != 0 or int(g._stats().get("runs", 0)) > 0 or g._wins() > 0 or g.host.best.has("cards_tip_hit"):
		return
	g.host.best[KEY] = "badge"
	# Don't repeat these as timed bubbles. Sorrel's later win/loss, shoe and
	# Hunt conversations are still separate.
	for tip in ["sit", "hit", "spells", "purse"]:
		g.host.best["cards_tip_" + tip] = 1


func arrive(g) -> bool:
	if g.preview_boot or g.dealer != "sorrel" or g.round_no != 1 or g.game_no != 1 or g._hunt() or g.house_broken or g.phase != "bet":
		return false
	var page := str(g.host.best.get(KEY, ""))
	if page in WELCOME:
		pages = WELCOME
		index = WELCOME.find(page)
		_speak(g)
		return true
	# Continue returns to the opening bet, with a reshuffled hand. Always
	# recalculate the new totals when the fresh cards land.
	waiting = page == "dealt"
	return waiting


func dealt(g) -> void:
	if not waiting:
		return
	waiting = false
	if g.dealer != "sorrel" or g.round_no != 1 or g.game_no != 1 or g.phase not in ["turn", "result"]:
		g.host.best.erase(KEY)
		return
	pages = NATURAL if g.phase == "result" else TURN.duplicate()
	if g.phase == "turn":
		if g._can_split():
			pages.insert(3, "split")
		if not g._can_double():
			pages.erase("double")
	index = 0
	_speak(g)


# The replay owns a separate table. A fixed pair puts both Split and
# Double in the lesson, even if the player's first run was a natural.
func replay(g) -> void:
	pages = REPLAY
	index = 0
	g.clock = 5.0
	g.stack_shown = g.dealer_stack
	g.gold_shown = g.gold
	g.af_kind = ""
	g.sounds_due.clear()
	_speak(g)


func _example(g) -> void:
	g.hidden = false
	g.open_hand = true
	g.stake = 2
	g.phase = "bet" if topic() in WELCOME else "turn"
	g.mine = []
	g.theirs = []
	if g.phase == "bet":
		return
	if topic() == "basics":
		g.mine = [g._card(1, 0), g._card(7, 3)]
		g.theirs = [g._card(11, 1), g._card(7, 2)]
	else:
		g.mine = [g._card(8, 0), g._card(8, 3)]
		g.theirs = [g._card(11, 1), g._card(8, 2)]
		if topic() == "spells":
			g.mine = [g._card(10, 0), g._card(10, 3), g._card(2, 1)]
			g.theirs[1] = g._card(7, 2)


func _speak(g) -> void:
	if pages == REPLAY:
		_example(g)
	since = g.clock
	g.host.hover = ""
	# Use the actual dealer's mouth, voice and game clock. Listening for
	# longer, or paging backwards, must not consume gameplay randomness.
	g.sounds_due = g.sounds_due.filter(func(cue): return cue[1] != "gt_v_sorrel")
	g.said_t = 1.05
	var state: int = g.rng.state
	g._voice_as("sorrel", "sorrel", line(g), 0.04, 1.0, 10)
	g.rng.state = state
	if pages == WELCOME:
		g.host.best[KEY] = topic()


func press(g, id: String) -> void:
	if not active():
		return
	match id:
		"lesson_badge":
			if topic() == "badge" and not read_badge:
				read_badge = true
				_speak(g)
		"lesson_skip": _finish(g, false)
		"lesson_back":
			if index > 0:
				index -= 1
				_speak(g)
		"lesson_next":
			if index + 1 == pages.size():
				_finish(g, pages == WELCOME)
			else:
				index += 1
				_speak(g)


func _finish(g, after_deal: bool) -> void:
	pages = []
	waiting = after_deal
	if waiting:
		g.host.best[KEY] = "dealt"
	else:
		g.host.best.erase(KEY)
	g.said_t = 0.0
	g.host.hover = ""
	g.sounds_due = g.sounds_due.filter(func(cue): return cue[1] != "gt_v_sorrel")


func _pad(h) -> bool:
	return "pad" in h and h.pad.active


func heading() -> String:
	match topic():
		"basics": return Words.t("Card values")
		"badge": return Words.t("Open Hand")
		"purse": return Words.t("Fairy gold")
		"bet": return Words.t("Your bet")
		"cards": return Words.t("Your hand")
		"natural": return Words.t("Twenty-one")
		"next_hand": return Words.t("Next hand")
		"actions": return Words.t("Hit or stay")
		"double": return Words.t("Double")
		"split": return Words.t("Split")
		"spells": return Words.t("Spells")
		"patrons": return Words.t("Patrons")
	return ""


func line(g) -> String:
	match topic():
		"basics": return Words.t("Beat my total without going over 21. Aces count as 1 or 11. J, Q and K count as 10.")
		"badge":
			if read_badge or g.host.hover == "lesson_badge":
				return Words.t("On your first turn, I'll show you both my cards. Gold badges are our own tricks. Pink ones are borrowed.")
			if g.host.touch:
				return Words.t("Every dealer has a trick, love. Hold a badge to read it. I show both my cards on your first turn.")
			if _pad(g.host):
				return Words.t("Every dealer has a trick, love. Focus a badge to read it. I show both my cards on your first turn.")
			return Words.t("Every dealer has a trick, love. Hover over a badge to read it. I show both my cards on your first turn.")
		"purse":
			return Words.t("You've got %d gold. I have %d. Survive five hands to move on, or empty my purse for a reward.") % [g.gold, g.dealer_stack]
		"bet":
			var bets: Array = g._bets()
			return Words.t("Bet %d, %d or %d gold. Win and my purse shrinks. Lose and yours does. No gold, no game!") % bets
		"cards":
			return Words.t("You've got %d. I have %d. Beat my total without going over 21. If we tie, you keep your bet.") % [g._my_total(), g.total(g.theirs, g._dealer_limit())]
		"natural":
			if g._my_total() == 21 and g.total(g.theirs, g._dealer_limit()) == 21:
				return Words.t("We both got 21! That's a push, love. You keep your bet. Aces count as 1 or 11. Faces count as 10.")
			if g._my_total() == 21:
				return Words.t("A perfect 21 on the deal! You win straight away. Aces count as 1 or 11. Faces count as 10.")
			return Words.t("I got 21 on the deal. That ends the hand straight away. Aces count as 1 or 11. Faces count as 10.")
		"next_hand":
			return Words.t("Next hand, beat my total without going over 21. Hit draws a card. End turn lets me play.")
		"actions":
			return Words.t("Hit draws a card. Aces count as 1 or 11. J, Q and K count as 10. End turn lets me play.")
		"double":
			return Words.t("Double raises your bet from %d to %d for one last card. Over 21? You can still cast a spell!") % [g.stake, g.stake * 2]
		"split":
			return Words.t("A pair! Split turns it into two hands. Each gets a new card and its own bet of %d gold.") % g.stake
		"spells":
			if pages == REPLAY:
				return Words.t("Flip turns +2 into -2. Your 18 beats my 17! Peek shows your next card. In play, tap a spell and confirm.")
			if g.host.touch:
				return Words.t("Flip swaps + and - on your last card. Peek shows the next one. Tap, then Confirm. One cast per dealer.")
			return Words.t("Flip swaps + and - on your last card. Peek shows your next draw. Each spell refills at the next dealer.")
		"patrons":
			return Words.t("Patrons help from these seats. Win one or buy one at the Market. Spider gives each spell an extra cast!")
	return ""


# Resolve each spotlight from the live layout. Spell rows, hands and buttons
# have different sizes on Deck, the narrow phone layout and the wide layout.
func _targets(g, table: Array) -> void:
	lit.clear()
	var side: Rect2 = g.side_at
	var ids: Array = []
	match topic():
		"badge":
			lit.append(g.first_badge.grow(3))
		"purse":
			lit.append(Rect2(side.position + Vector2(4, 2), Vector2(floorf(side.size.x * 0.5) - 3, 35)))
			lit.append(g.purse_label.grow(2))
		"basics", "cards", "natural", "next_hand":
			for house in [true, false]:
				var origin: Vector2 = g._theirs_center(0) if house else g._mine_center(0)
				var last: Vector2 = g._theirs_center(1) if house else g._mine_center(1)
				var size := Vector2(30, 42)
				if g.host.touch and g.has_method("_play_size"):
					size = g._play_size(house)
				lit.append(Rect2(origin - size / 2, last - origin + size + Vector2(31, 0)).grow(3))
		"patrons":
			lit.append(g._seat_rect(0).merge(g._seat_rect(g.seats - 1)).grow(3))
		"bet": ids = ["bet/0", "bet/1", "bet/2"]
		"actions": ids = ["hit", "stand"]
		"double": ids = ["double"]
		"split": ids = ["split"]
		"spells": ids = ["cast/flip", "cast/peek"]
	if not ids.is_empty():
		var bounds := Rect2()
		for hit in table:
			if hit[0] in ids:
				bounds = bounds.merge(hit[1]) if bounds.has_area() else hit[1]
		if bounds.has_area():
			if topic() == "spells":
				bounds = bounds.grow_side(SIDE_TOP, 16)
			lit.append(bounds.grow(3))


func _shine(h, rect: Rect2, t: float) -> void:
	var cv: CanvasItem = h.canvas
	var pulse := 0.5 + 0.5 * sin(4 * t)
	var tint := GOLD.lerp(Color("#fff9d4"), pulse)
	var r := Rect2(rect.position.round(), rect.size.round())
	for layer in [4, 2, 1, 0]:
		var points: PackedVector2Array = h.cut_rect(r.grow(layer), 5 + layer)
		points.append(points[0])
		var color := Color(GOLD, 0.08 + pulse * 0.08) if layer > 1 else (INK if layer == 1 else tint)
		cv.draw_polyline(points, color, 2 if layer != 0 else 1)
	for p in [r.position + Vector2(2, 2), r.end - Vector2(2, 2)]:
		cv.draw_colored_polygon(h.cut_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), 2), INK)
		cv.draw_colored_polygon(PackedVector2Array([p + Vector2(0,-3),p+Vector2(3,0),p+Vector2(0,3),p+Vector2(-3,0)]), tint)
		cv.draw_rect(Rect2(p - Vector2.ONE, Vector2(2,2)), Color.WHITE)


func _shade(h, box: Rect2, at: int) -> void:
	if not box.has_area():
		return
	if at >= lit.size():
		h.canvas.draw_rect(box, Color(0.05, 0.015, 0.12, 0.27))
		return
	var r := box.intersection(lit[at])
	if not r.has_area():
		_shade(h, box, at + 1)
		return
	_shade(h, Rect2(box.position, Vector2(box.size.x, r.position.y - box.position.y)), at + 1)
	_shade(h, Rect2(box.position.x, r.end.y, box.size.x, box.end.y - r.end.y), at + 1)
	_shade(h, Rect2(box.position.x, r.position.y, r.position.x - box.position.x, r.size.y), at + 1)
	_shade(h, Rect2(r.end.x, r.position.y, box.end.x - r.end.x, r.size.y), at + 1)


func _pointer(h, t: float) -> void:
	if lit.is_empty():
		return
	var r := lit[0]
	var axis := Vector2.DOWN
	match topic():
		"badge": axis = Vector2.LEFT
		"basics", "cards", "natural", "next_hand": axis = Vector2.LEFT
		"spells": axis = Vector2.RIGHT
		"purse": return
	var p := (r.get_center() - axis * (r.size / 2 + Vector2.ONE * (5 + roundf(1.5 * sin(5 * t))))).round()
	var side := axis.orthogonal()
	for i in [1, 0]:
		var pts := PackedVector2Array([p + axis * i, p - axis * (7+i) + side * (7+i*2), p - axis * (5+i), p - axis * (7+i) - side * (7+i*2)])
		h.canvas.draw_colored_polygon(pts, INK if i else GOLD)


func _sample(g, t: float) -> void:
	var h = g.host
	var center: Vector2 = g.felt_at.position + Vector2(392 if pages == REPLAY and topic() == "spells" else 362, 214)
	var r := Rect2(center - Vector2(57, 26), Vector2(114, 52))
	sample = r
	h.canvas.draw_colored_polygon(h.cut_rect(r.grow(2), 6), INK)
	h.canvas.draw_colored_polygon(h.cut_rect(r.grow(1), 5), GOLD)
	h.canvas.draw_colored_polygon(h.cut_rect(r, 5), NIGHT)
	if topic() == "patrons":
		g._draw_print("spider", Rect2(r.position+Vector2(4, 2), Vector2(34,48)), GOLD, clampf(t / g.PatronMotion.SPAN, 0, 1), g.PatronMotion.SEAT)
		h.txt_c(center.x + 18, center.y - 17, Words.t("Spider"), "strong", GOLD)
		h.txt_c(center.x + 18, center.y + 1, Words.t("+1 cast"), "body", MINT)
	else:
		# The spell preview must never touch the live card or advance the shoe.
		var trial: Array = g.mine.duplicate(true)
		trial[-1].neg = not trial[-1].neg
		g._draw_card_face(trial[-1], r.position + Vector2(5, 5))
		h.txt_c(center.x + 18, center.y - 18, Words.t("Flip"), "strong", GOLD)
		h.txt_c(center.x, center.y, str(g._my_total()), "strong", PAPER)
		h.txt_c(center.x + 36, center.y, str(g.total(trial, g._limit())), "strong", MINT)
		var p := center + Vector2(18, 9)
		h.canvas.draw_line(p - Vector2(5, 0), p + Vector2(3, 0), GOLD, 2)
		h.canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(6,0),p+Vector2(0,-4),p+Vector2(0,4)]), GOLD)


func draw(menu, view: Rect2, table: Array, example = null) -> void:
	var h = menu.host
	var g = example if example != null else h.game
	var cv: CanvasItem = h.canvas
	var t: float = maxf(0, g.clock - since)
	_targets(g, table)
	_shade(h, view, 0)
	for r in lit:
		_shine(h, r, t)
	_pointer(h, t)
	sample = Rect2()
	if topic() == "badge":
		h.hits.append(["lesson_badge", g.first_badge.grow(4), true])
	if topic() == "patrons" or (topic() == "spells" and g.phase == "turn" and not g.mine.is_empty()):
		_sample(g, t)
	# A left-hand speech bubble keeps Sorrel, the cards, and the controls on
	# the table visible. Fit the text vertically even in translated layouts.
	var body := line(g)
	var wide := 150.0 if pages == REPLAY and topic() == "spells" and h.touch else 172.0
	var face := "read" if h.touch and "mobile_type" in h else "body"
	var step := 18 if face == "read" else 15
	var count: int = h.lines(wide - 22, body, face)
	if count * step > 108:
		face = "body"
		step = 15
		count = h.lines(wide - 22, body, face)
	var bh := 34 if h.touch else 26
	var height := 45 + (108 if h.touch else 90) + bh
	var origin: Vector2 = g.felt_at.position + Vector2(5, 55 if h.touch else 61)
	panel = Rect2(origin, Vector2(wide, height))
	var shadow := panel.grow(2)
	shadow.position.y += 2
	cv.draw_colored_polygon(h.cut_rect(shadow, 8), Color(0.03, 0, 0.07, 0.72))
	cv.draw_colored_polygon(h.cut_rect(panel.grow(1), 7), GOLD)
	cv.draw_colored_polygon(h.cut_rect(panel, 7), NIGHT)
	var paper := Rect2(origin + Vector2(3, 25), Vector2(wide - 6, height - bh - 34))
	cv.draw_colored_polygon(h.cut_rect(paper, 4), PAPER)
	var tail := Vector2(paper.end.x - 1, paper.position.y + 12)
	cv.draw_colored_polygon(PackedVector2Array([tail, tail + Vector2(16,-10),tail + Vector2(0,10)]), PAPER)
	h.txt(origin + Vector2(9, 4), heading(), "strong", GOLD)
	var label := "%d / %d" % [index + 1, pages.size()]
	h.txt(origin + Vector2(wide - 9 - h.width(label, "body"), 5), label, "body", MINT)
	var top: float = roundf(paper.get_center().y - count * step / 2.0) - 1
	text_rect = Rect2(origin.x + 11, top, wide - 22, count * step)
	h.wrap(Vector2(origin.x + 11, top), wide - 22, body, face, INK, step)
	var y: float = panel.end.y - bh - 5
	var prev := index > 0
	if prev:
		menu._btn("lesson_back", Rect2(origin.x + 5, y, 32, bh), "<")
	menu._btn("lesson_skip", Rect2(origin.x + (40 if prev else 5), y, 53 if prev else 88, bh), "Skip")
	var advance := "Next"
	if index == pages.size() - 1:
		advance = "Ready" if pages == WELCOME else "Got it"
	menu._btn("lesson_next", Rect2(origin.x + 96, y, wide - 101, bh), Words.t(advance), true)
