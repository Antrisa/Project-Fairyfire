extends RefCounted
const Words := preload("res://scripts/words.gd")
# Gamepad navigation for the custom-drawn table. The buttons drawn this frame
# are the source of truth. No virtual mouse, Steam client or fixed hit positions.
const DIRECTIONS := {
	JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT,
	JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN,
}
const COLORS := {"A": "#9ce8b7", "B": "#ffa4a5", "X": "#97d8ff", "Y": "#ffdc76"}
const PARK := Vector2(-2000, -2000)
const FIRST_DELAY := 0.38
const NEXT_DELAY := 0.135

var active := false
var device := -1
var focus := ""
var items := {}  # button id -> live bounds, including read-only inspection targets
var order: Array = []
var screen := ""
var return_to := ""
var pending := ""
var managed := ""
var _stick := Vector2.ZERO
var _held := Vector2.ZERO
var _repeat := 0.0
var _source := -1
var _triggers := {}
var _updated := false
var _read_only := {}
var _hide_cursor := false


func reset(h) -> void:
	cancel_motion()
	screen = ""
	focus = ""
	managed = ""
	pending = ""
	return_to = ""
	items.clear()
	order.clear()
	h.hover = ""
	_updated = false


func cancel_motion() -> void:
	_held = Vector2.ZERO
	_stick = Vector2.ZERO
	_source = -1
	_triggers.clear()


func connected(h, id: int, available: bool) -> void:
	if available:
		if not active and not h.dragging:
			_activate(h, id)
	elif device == id:
		var others := Input.get_connected_joypads()
		if others.is_empty():
			release(h)
		else:
			cancel_motion()
			device = others[0]


func release(h) -> void:
	if not active:
		return
	active = false
	device = -1
	h.hover = ""
	cancel_motion()
	if _hide_cursor and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hide_cursor = false


func _activate(h, id: int) -> void:
	if active and id == device:
		return
	cancel_motion()
	active = true
	device = id
	h.touch = false
	h.touch_armed = ""
	h.touch_id = ""
	h.touch_t = -1.0
	h.touch_reading = false
	h.drag_id = ""
	h.dragging = false
	if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		_hide_cursor = true
	h.hover = focus


func handle(h, e: InputEvent) -> bool:
	if e is InputEventJoypadMotion:
		_axis(h, e)
		return true
	if e is InputEventJoypadButton:
		if not e.pressed:
			if device == e.device and _source == e.button_index:
				_held = Vector2.ZERO
			return true
		_activate(h, e.device)
		if DIRECTIONS.has(e.button_index):
			_start_move(h, DIRECTIONS[e.button_index], e.button_index)
		else:
			_held = Vector2.ZERO
			_button(h, e.button_index)
		return true
	if active:
		if e is InputEventMouseMotion and e.relative.length_squared() < 0.25:
			return true
		if e is InputEventMouseMotion or e is InputEventMouseButton or (e is InputEventKey and e.pressed):
			release(h)
	return false


func _axis(h, e: InputEventJoypadMotion) -> void:
	if e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		if e.axis_value < 0.3:
			_triggers.erase(e.axis)
		elif e.axis_value > 0.65 and not _triggers.has(e.axis):
			_activate(h, e.device)
			_triggers[e.axis] = true
			if _ready_for_input(h) and not _menu(h):
				_quick(h, e.axis == JOY_AXIS_TRIGGER_RIGHT)
		return
	if e.axis not in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		return
	if absf(e.axis_value) >= 0.56:
		_activate(h, e.device)
	if not active or e.device != device:
		return
	if e.axis == JOY_AXIS_LEFT_X:
		_stick.x = e.axis_value
	else:
		_stick.y = e.axis_value
	# Hysteresis keeps a resting stick from stealing mouse focus or scrolling.
	if _stick.abs().max_axis_index() == Vector2.AXIS_X:
		if absf(_stick.x) >= 0.56:
			_start_move(h, Vector2(signf(_stick.x), 0), -2)
			return
	elif absf(_stick.y) >= 0.56:
		_start_move(h, Vector2(0, signf(_stick.y)), -2)
		return
	if _source == -2 and _stick.dot(_held) < 0.30:
		_held = Vector2.ZERO


func _start_move(h, direction: Vector2, source: int) -> void:
	if _held == direction and _source == source:
		return
	_held = direction
	_source = source
	_repeat = FIRST_DELAY
	_move(h, direction)


func tick(h, delta: float) -> void:
	if active and _held != Vector2.ZERO:
		_repeat -= delta
		if _repeat <= 0.0:
			_repeat = NEXT_DELAY
			_move(h, _held)


func _menu(h) -> bool:
	return h.menu != null and h.menu.active()


func _context(h) -> String:
	if _menu(h):
		return "menu/" + h.menu.top()
	var g = h.game
	if g._af_busy() or g._shedding():
		return "busy"
	if g.phase == "reward" and g.clock - g.offer_at < 0.39:
		return "busy"
	if g.deck_view:
		return "deckview"
	if g.record_all:
		return "record"
	if not g.dice_wait.is_empty():
		return "dice"
	if g._rider_lesson() or (g.phase == "decks" and g.hunt_story >= 0):
		return "story"
	if g.phase == "turn":
		if g.switch_pick:
			return "switch"
		if g.armed >= 0:
			return "target"
	return g.phase


func _ready_for_input(h) -> bool:
	return _updated and screen == _context(h)


func _matches(id: String, options: Array) -> bool:
	for prefix in options:
		if (id.begins_with(prefix) if prefix.ends_with("/") else id == prefix):
			return true
	return false


func _allowed(id: String, enabled: bool) -> bool:
	if screen.begins_with("menu/"):
		return enabled
	if id == "market_accept":
		return false  # A on a focused card already accepts it
	match screen:
		"busy", "title", "deal", "dealer", "dying", "farewell": return false
		"book": return id.begins_with("book/") or (enabled and id.begins_with("book_"))
		"story": return id == "hunt_story"
		"deckview": return false
		"record": return enabled and id in ["record_all", "record_prev", "record_next"]
		"dice": return enabled and (id.begins_with("die/") or id == "die_ok")
		"switch": return id.begins_with("glam/")
		"target": return id.begins_with("hand/")
		"over", "won": return enabled and id in ["keep", "again", "leave", "record_all"]
		"pickdark": return enabled and _matches(id, ["seat/", "cast/", "skip"])
		"pick", "pickspell", "swap": return enabled and _matches(id, ["pick/", "seal/", "swap/", "skip", "seal_card"])
		"pack", "reward", "sweep":
			if not _matches(id, ["pack/", "offer/", "sweep/", "pack_reveal", "skip", "sell", "market_page", "market_cancel", "seat/", "cast/", "held/", "charm_page", "deckview", "route/"]):
				return false
	# Unaffordable items still have descriptions. Activation rechecks enabled.
	return enabled or _matches(id, ["shoe_tip", "chips_tip", "limit/", "route/", "power/", "pack/", "offer/", "buy/"])


func _default(g) -> String:
	var preferred: Array
	match screen:
		"menu/": preferred = ["continue", "new"]
		"menu/confirm": preferred = ["no"]
		"menu/lesson": preferred = ["lesson_next"]
		"menu/pause": preferred = ["resume"]
		"menu/manage", "menu/controls": preferred = ["back"]
		"menu/settings": preferred = ["fullscreen", "windowed"]
		"menu/language": preferred = ["locale/" + Words.locale]
		"decks": preferred = ["deck_go"]
		"book": preferred = ["book_tab/%d" % g.book_tab, "book_close"]
		"bet": preferred = ["bet/0", "bet/1", "bet/2"]
		"turn": preferred = ["hit", "stand"]
		"insure": preferred = ["insure/0"]
		"result": preferred = ["next"]
		"shop": preferred = ["buy/", "leave_shop"]
		"pack" when g._pack_revealing(): preferred = ["pack_reveal"]
		"pack", "reward", "sweep": preferred = ["pack/", "offer/", "sweep/", "seat/", "cast/", "pack_reveal", "skip"]
		"pickdark": preferred = ["cast/", "seat/", "skip"]
		"pick", "pickspell", "swap": preferred = ["pick/", "seal/", "swap/", "skip"]
		"over", "won": preferred = ["keep", "again"]
		"dice": preferred = ["die/"]
		_: preferred = []
	return _first(preferred) if not preferred.is_empty() else (str(order[0]) if order else "")


func _first(prefixes: Array) -> String:
	for prefix in prefixes:
		for id in order:
			if id == prefix or (prefix.ends_with("/") and id.begins_with(prefix)):
				return id
	return str(order[0]) if order else ""


func _reading_order(a: String, b: String) -> bool:
	var p: Vector2 = items[a].get_center()
	var q: Vector2 = items[b].get_center()
	return p.y < q.y if absf(p.y - q.y) > 0.01 else p.x < q.x


func _select(h, id: String, sound := true) -> void:
	if focus != id and sound and not id.is_empty():
		h.sfx("gt_hover", 1.0, -13.0)
	focus = id
	if active:
		h.hover = focus


func _cycle(h, step: int) -> void:
	if order.is_empty():
		return
	_select(h, order[posmod(order.find(focus) + step, order.size())])


func _quick(h, inventory: bool) -> void:
	var id := _default(h.game)
	if inventory:
		id = _first(["cast/", "seat/", "held/", "deckview"])
	_select(h, id)


func _move(h, direction: Vector2) -> void:
	if not _ready_for_input(h) or not items.has(focus):
		return
	var origin: Rect2 = items[focus]
	var side := direction.orthogonal()
	var best := INF
	var dest := ""
	for id in order:
		var target: Rect2 = items[id]
		var delta := target.get_center() - origin.get_center()
		# The two title rows have different button widths. Keep left/right
		# on the current row even if a diagonal button is closer.
		if screen == "menu/" and direction.x != 0 and not is_zero_approx(delta.y):
			continue
		var forward := delta.dot(direction)
		if forward < 2:
			continue
		var cross := absf(delta.dot(side))
		# Prefer a neighbour in the same row/column even for wide controls.
		var gap := maxf(0.0, cross - (origin.size + target.size).dot(side.abs()) * 0.5)
		var score := forward + 0.35 * cross + 3.0 * gap
		if score < best:
			dest = id
			best = score
	if not dest.is_empty():
		_select(h, dest)


func pointer() -> Vector2:
	return items[focus].get_center() if items.has(focus) else PARK

func _button(h, button: int) -> void:
	var g = h.game
	if button == JOY_BUTTON_START:
		if h.menu != null and h.menu._in_practice():
			h.menu.close()
			return
		if h.menu != null and h.menu.top() == "lesson":
			h.menu.open("pause")
			return
		if h.menu != null and h.menu.top() != "":
			h.menu.close()
		elif g.phase == "title" and not _menu(h):
			g.click()
		elif h.menu != null and g.phase not in ["decks", "book", "title"]:
			h.menu.cancel()
		return
	if button in [JOY_BUTTON_Y, JOY_BUTTON_BACK]:
		if h.menu != null and (g.phase != "title" or h.menu.active()):
			if h.menu.top() == "controls":
				h.menu.close()
			else:
				h.menu.open("controls")
		return
	if button == JOY_BUTTON_B:
		_back(h)
		return
	if not _ready_for_input(h):
		return
	match button:
		JOY_BUTTON_LEFT_SHOULDER: _cycle(h, -1)
		JOY_BUTTON_RIGHT_SHOULDER: _cycle(h, 1)
		JOY_BUTTON_X:
			if _can_manage(h):
				_manage(h)
		JOY_BUTTON_A: _accept(h)


func _back(h) -> void:
	var g = h.game
	if _menu(h):
		if h.menu.top() == "manage":
			pending = managed
		h.menu.cancel()
	elif g.deck_view:
		g.press("deckview_close")
		pending = "deckview"
	elif g.record_all:
		g.press("record_all")
		pending = "record_all"
	elif g.phase == "book":
		g.press("book_close")
		pending = "grimoire" if g.phase == "title" else "book"
	elif g.phase == "decks":
		g.cancel()
	elif g.phase == "turn" and g.switch_pick:
		g.switch_pick = false
		g.message = ""
		pending = "cast/swap"
	elif g.phase == "turn" and g.armed >= 0:
		g.press("held/%d" % g.armed)
	elif g.phase in ["shop", "pack"] and not g.sell_what.is_empty():
		g.mimic_preview = ""
		pending = g.sell_what.replace("spell/", "cast/")
		g.sell_what = ""
	elif _matches(focus, ["power/", "route/", "look/", "shoe_tip", "chips_tip", "limit/"]):
		_quick(h, false)
	elif h.menu != null and g.phase != "title":
		h.menu.cancel()


func _accept(h) -> void:
	var g = h.game
	if screen in ["dying", "title", "deckview"]:
		g.click()
		if screen == "deckview":
			pending = "deckview"
		return
	if not items.has(focus):
		return
	if _menu(h):
		h.sfx(h.menu.press_sound(focus))
		h.menu.press(focus)
		_updated = false
		return
	if _read_only.has(focus) or focus.begins_with("look/"):
		return
	if focus.begins_with("seat/") and g.phase not in ["shop", "pack", "pickdark"]:
		if _can_manage(h):
			_manage(h)
		return
	# Never activate a read-only, disabled or stale control.
	for hit in h.hits:
		if hit[0] == focus and hit[2]:
			var was := focus
			h.sfx(g.press_sound(was))
			g.press(was)
			_updated = false
			if was in ["sell", "mimic_confirm"]:
				pending = _default(g)
			elif was == "mimic_feed":
				pending = "market_cancel"
			elif g.phase in ["shop", "pack"] and not g.sell_what.is_empty() and _matches(was, ["seat/", "cast/"]):
				pending = "mimic_feed" if g.Feast.ready(g) else "sell"
			elif was.begins_with("deck/") and g.phase == "decks" and g.DECKS.keys().find(g.deck_sel) == was.substr(5).to_int():
				pending = "deck_go"
			elif was.begins_with("book_leaf/"):
				pending = "book_tab/%d" % g.book_tab
			return


func _can_manage(h) -> bool:
	return not _menu(h) and not h.game.market.is_card(h.game, focus) and h.game.draggable(focus) and screen in ["bet", "insure", "turn", "result", "pack", "shop", "reward", "sweep"]


func _manage(h) -> void:
	managed = focus
	h.menu.open("manage")


func _discard(h, id: String) -> void:
	var g = h.game
	if g != null and g.draggable(id):
		g.drop(id, g.trash_at.get_center())


func manage_press(h, id: String) -> void:
	var g = h.game
	h.menu.close()
	if not g.draggable(managed):
		return
	pending = managed
	match id:
		"item_sell":
			g.sell_what = ""
			g.press(managed)
			pending = "sell"
		"item_left", "item_right":
			var to := managed.substr(5).to_int() + (-1 if id == "item_left" else 1)
			if to >= 0 and to < g.patrons.size():
				g.drop(managed, g._seat_rect(to).get_center())
				pending = "seat/%d" % to
		"item_discard":
			pending = ""
			h.menu.confirm(Words.t("Discard %s for no gold?") % Words.t(_item_name(g)), _discard.bind(h, managed))


func _item_name(g) -> String:
	if managed.begins_with("seat/"):
		return g.PATRONS[g.patrons[managed.substr(5).to_int()]][0]
	if managed.begins_with("held/"):
		return g.CHARMS[g.held[managed.substr(5).to_int()].id][0]
	return g.SPELLS[managed.substr(5)][0]


func draw_manage(h, view: Rect2) -> void:
	var g = h.game
	var r := Rect2(view.get_center() - Vector2(125, 81), Vector2(250, 162))
	var y: float = h.menu._box(r, _item_name(g))
	var x := r.position.x + 15
	if managed.begins_with("seat/"):
		var i := managed.substr(5).to_int()
		h.menu._btn("item_left", Rect2(x, y, 107, 20), "Move left", false, i > 0)
		h.menu._btn("item_right", Rect2(x + 113, y, 107, 20), "Move right", false, i + 1 < g.patrons.size())
	if g.phase in ["pack", "shop"] and not managed.begins_with("held/"):
		h.menu._btn("item_sell", Rect2(x, y + 26, 220, 20), "Review sale")
	h.menu._btn("item_discard", Rect2(x, y + 52, 220, 20), "Discard")
	h.menu._btn("back", Rect2(x, y + 78, 220, 20), "Back", true)


func draw_controls(h, view: Rect2) -> void:
	var r := Rect2(view.get_center() - Vector2(186, 138), Vector2(372, 276))
	var y: float = h.menu._box(r, "Controller")
	var x := r.position.x + 22
	for line in [
		["D-pad / stick", "Move focus. Highlight a card or crystal to read it."],
		["A", "Choose, play or advance."],
		["B", "Back, cancel a target or pause."],
		["X", "Manage a Patron, spell or charm."],
		["Y", "Show or close this guide."],
		["LB / RB", "Cycle through every available item."],
		["LT / RT", "Jump to actions or inventory."],
		["Menu", "Pause or resume."],
	]:
		if COLORS.has(line[0]):
			_glyph(h, Vector2(x + 5, y + 7), line[0])
		else:
			h.txt(Vector2(x, y), line[0], "label", h.GOLD)
		h.wrap(Vector2(x + 85, y), r.size.x - 118, line[1], "label", h.INK, 11)
		y += 19
	h.wrap(Vector2(x, y + 3), r.size.x - 44, "At the market or in a pack, select a Patron or spell, then choose Sell. You can also move Patrons with X.", "label", h.TEAL, 13.0)
	h.menu._btn("back", Rect2(r.get_center().x - 50, r.end.y - 32, 100, 20), "Back", true)


func _glyph(h, center: Vector2, key: String) -> void:
	var r := Rect2(center - Vector2(6, 6), Vector2(13, 13))
	h.canvas.draw_colored_polygon(h.cut_rect(r.grow(1), 4), h.BACK)
	h.canvas.draw_colored_polygon(h.cut_rect(r, 4), Color(COLORS[key]))
	h.txt_c(center.x + 0.5, center.y - 5.5, key, "label", h.BACK)


func guide(h, at: Vector2, labels: Array) -> void:
	for pair in labels:
		_glyph(h, at + Vector2(6, 0), pair[0])
		h.txt(at + Vector2(16, -6), pair[1], "label", h.IVORY)
		at.x += 23 + h.width(pair[1], "label")


func header(h) -> void:
	var labels := [["B", "Skip" if screen == "menu/lesson" else "Back"]]
	if not _read_only.has(focus) and not focus.begins_with("look/"):
		labels.push_front(["A", "Next" if screen in ["result", "dying", "story"] else "Select"])
	# During the chase keep the confirmation and back prompts left of the horn.
	if h.game.waymarks.chase_shown(h.game):
		if labels.size() == 2:
			labels[1][1] = ""
	elif _can_manage(h):
		labels.append(["X", "Items"])
	else:
		labels.append(["Y", "Help"])
	guide(h, Vector2(10, 13), labels)


func _outline(h, box: Rect2) -> void:
	var r := Rect2(box.position.round(), box.size.round()).grow(1)
	var color: Color = h.GOLD.lerp(h.IVORY, 0.45 + 0.35 * sin(h.menu.clock * 4.0))
	h.canvas.draw_rect(r.grow(1), Color("#100c22"), false, 2.0)
	h.canvas.draw_rect(r, color, false, 1.0)
	var n := minf(7.0, minf(r.size.x, r.size.y) * 0.45)
	for x in [r.position.x, r.end.x]:
		for y in [r.position.y, r.end.y]:
			h.canvas.draw_rect(Rect2(x if x == r.position.x else x - n, y - 1, n, 2), h.IVORY)
			h.canvas.draw_rect(Rect2(x - 1, y if y == r.position.y else y - n, 2, n), h.IVORY)


func after_draw(h, hits: Array) -> void:
	var g = h.game
	var current := _context(h)
	var changed := screen != current
	if changed:
		if current.begins_with("menu/") and not screen.begins_with("menu/"):
			return_to = focus
		elif screen.begins_with("menu/") and not current.begins_with("menu/"):
			if pending.is_empty():
				pending = return_to
			return_to = ""
		screen = current
		_held = Vector2.ZERO
	items.clear()
	_read_only.clear()
	for hit in hits:
		if _allowed(hit[0], hit[2]):
			items[hit[0]] = hit[1]
			if not hit[2]:
				_read_only[hit[0]] = true
	order = items.keys()
	order.sort_custom(_reading_order)
	if items.has(pending):
		_select(h, pending, false)
	elif changed or not items.has(focus):
		_select(h, _default(g), false)
	elif screen in ["pack", "reward"] and focus == "skip" and not _updated:
		_select(h, _default(g), false)
	pending = ""
	_updated = true
	if not active:
		return
	h.hover = focus
	if items.has(focus):
		_outline(h, items[focus])
	if screen == "menu/" and not items.is_empty():
		var at := Vector2(479, 331) if h.main.saved_run != null else Vector2(244, 336)
		var bar := Rect2(at, Vector2(152, 18))
		h.canvas.draw_colored_polygon(h.cut_rect(bar, 4), Color("#110e24", 0.92))
		guide(h, at + Vector2(10, 9), [["A", "Select"], ["Y", "Controls"]])
	elif screen == "title":
		guide(h, Vector2(612 - h.width("Skip intro", "label"), 342), [["A", "Skip intro"]])
