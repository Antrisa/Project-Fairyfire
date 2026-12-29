extends CanvasLayer
const Words := preload("res://scripts/words.gd")
# Glimmerjack's host: the table the game (scripts/arcade_cards.gd) draws on and talks to. It started as Echo Landing's
# arcade cabinet (Project-Deneb scripts/arcade.gd, art24) and keeps the same names, so the game script runs unchanged:
# canvas, hits, hover, drag_id, dragging, txt/txt_c/wrap/width/lines, button, panel, cut_rect, scope, dot, sfx, best,
# record, hide_game, main, and the fae colours. Only the fae look is kept; Belt Runner, Three in a row and the
# datapad look stay in Echo Landing. The 640 x 360 stage gains space for the phone layout when available.
const MobileType = preload("res://scripts/mobile_type.gd")
const MobileLayout = preload("res://scripts/mobile_layout.gd")
const Pad = preload("res://scripts/fonts.gd")
const Cards = preload("res://scripts/arcade_cards.gd")
const Menus = preload("res://scripts/menus.gd")

var CREAM := Color("#1d1830")
var PANEL := Color("#2b2344")
var IVORY := Color("#fff6dc")
var INK := Color("#eee6fa")
var MUTED := Color("#c6badf")
var RULE := Color("#4a3d6b")
var OCHRE := Color("#e0b84e")
var ORANGE := Color("#7a4fb0")
var TEAL := Color("#7fd6b4")
var COPPER := Color("#5b3f8f")
var COPPER_DARK := Color("#2a1c47")
var COPPER_LIT := Color("#b995e8")
var SCREEN := Color("#16201c")
var SCREEN_LINE := Color("#1f2c26")
var SCREEN_TEXT := Color("#d9f2e2")
var RED := Color("#e0607a")
var GOLD := Color("#f0cc60")
var BACK := Color("#120e20")
var EDGE := Color("#6a55a0")
var HILITE := Color("#4a3d6b")
var SHADE := Color("#1a1430")
var BTN_LIT_EDGE := Color("#3f2670")
var BTN_LIT_TOP := Color("#a680dc")
var BTN_LIT_BOT := Color("#5a3890")
var BTN_OFF := Color("#221b36")
var PANEL_HOVER := Color("#3a2f5c")
var BRAND := "Glimmerjack"
var SUB := "FAE CASINO"
var text_shadow := true          # light words get a dark drop shadow (txt)

var open := false
var main = null                 # scripts/main.gd: sfx, the music player (main.music_director), the save file
var game = null                 # the game on the screen
var kind := "cards"
var best := {}                  # the save: best run, wins, decks, tips seen, the market snapshot (main.gd saves it)
var canvas: Node2D
var hits: Array = []            # [id, Rect2, enabled] for the buttons drawn this frame
var hover := ""
var drag_id := ""               # a button held down that can be carried (patrons and spells)
var drag_from := Vector2.ZERO
var dragging := false           # ... and it has moved far enough to be a drag, not a click
var view := Rect2(0, 0, 640, 360)
var adaptive := OS.has_feature("mobile") or (OS.is_debug_build() and "--mobile-preview" in OS.get_cmdline_user_args())
var mobile_type: MobileType
var backdrop := Rect2()
var _window := Vector2.ZERO
var _safe := Rect2()
var _cutout := Rect2()
var _inset_check := 0.0
var _bars := preload("res://scripts/window_bars.gd").new()
var menu = null                # scripts/menus.gd: the main menu, Settings, pause, credits (main.gd makes it)
var top: Node2D                 # where the menus draw: above the table and above the opening scene

signal left(from_phase: String)  # the game asked to close (Esc): main.gd decides what that means here


# A practice table borrows the menu canvas. It needs no input handlers,
# process loop, save manager or second set of controller connections.
var practice := false


func _ready() -> void:
	if practice:
		visible = false
		set_process(false)
		return
	if adaptive:
		_bars.refresh()
	layer = 18
	canvas = Node2D.new()
	add_child(canvas)
	canvas.draw.connect(_draw_all)
	top = Node2D.new()
	add_child(top)
	top.draw.connect(_draw_menus)
	visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_inset_check = 0.0


# A rotation can move the camera cutout without changing the window dimensions.
func _sync_layout(delta: float) -> void:
	var size := get_viewport().get_visible_rect().size
	_inset_check -= delta
	if _window != size or _inset_check <= 0.0:
		_inset_check = 0.20
		_cutout = Rect2(DisplayServer.get_display_safe_area()) if OS.has_feature("mobile") else Rect2()
		_bars.refresh()
	# Match a rotated cutout with the same frame's Android measurements.
	if _window == size and _bars.pending:
		return
	var safe := _bars.usable(size, _cutout)
	if _window != size or _safe != safe:
		_fit_window(size, safe)


func _fit_window(size: Vector2, safe: Rect2) -> void:
	_window = size
	_safe = safe
	var fit := MobileLayout.fit(size, safe)
	view = Rect2(Vector2.ZERO, fit.size)
	transform = fit.transform
	if mobile_type == null:
		mobile_type = MobileType.new()
	mobile_type.scale = maxf(1, transform.x.x)
	backdrop = fit.backdrop
	if game != null and game.phase == "title" and is_instance_valid(game.opening):
		_place_opening()
	# Cancel an in-flight gesture if its target moved. Don't disturb the hand or a selection.
	touch_id = ""
	touch_t = -1.0
	touch_reading = false
	drag_id = ""
	dragging = false
	touch_pos = PARK
	hover = touch_armed
	hits.clear()
	menu_hits.clear()
	canvas.queue_redraw()
	top.queue_redraw()


# Keep the logo aligned with the menu in the safe area. Background, fades
# and diamond wipe extend to the farther physical edge, including the cutout.
func _place_opening() -> void:
	var center := ((view.size - MobileLayout.BASE) * 0.5).round()
	var pad := (center - backdrop.position).max(backdrop.end - center - MobileLayout.BASE).ceil()
	var op = game.opening
	if op.position != center or op.overscan != pad:
		op.position = center
		op.overscan = pad
		op.queue_redraw()


func start(_which: String = "cards") -> void:
	if adaptive:
		touch = true
		_sync_layout(0)
	_clear_touch_choice()
	drag_id = ""
	dragging = false
	for ch in get_children():
		if ch != canvas and ch != top:
			ch.queue_free()              # (an opening left from before)
	game = Cards.new(self)
	# The splash can finish between host ticks. Position the opening before
	# making the cabinet visible, including overscan behind the camera cutout.
	if adaptive and game.phase == "title" and game._opening_node() != null:
		_place_opening()
	open = true
	visible = true
	hover = ""
	sfx("click")
	canvas.queue_redraw()


func hide_game() -> void:
	var from := ""
	if game != null:
		from = str(game.phase)
		game.save_market()
	open = false
	visible = false
	game = null
	for ch in get_children():
		if ch != canvas and ch != top:
			ch.queue_free()              # (the opening scene, if it was up)
	left.emit(from)


# A run ended: keep the best.
func record(score: int) -> bool:
	if score > int(best.get(kind, 0)):
		best[kind] = score
		return true
	return false


func sfx(sound: String, pitch: float = 1.0, db: float = 0.0) -> void:
	if main != null:
		main.sfx(sound, pitch, db)


func _process(delta: float) -> void:
	if not open or game == null:
		return
	if adaptive:
		_sync_layout(delta)
	_touch_hold(delta)
	if menu != null:
		menu.update(delta)
	if menu == null or not menu.pausing():
		game.update(minf(delta, 0.05))   # (the table stands still under the pause menu and its screens)
	if top.get_index() != get_child_count() - 1:
		move_child(top, -1)              # the menus stay over the opening scene the game adds
	canvas.queue_redraw()
	top.queue_redraw()


func handle_input(event: InputEvent) -> void:
	if game == null:
		return
	# Some backends emit stationary mouse events each frame. They must not
	# cancel a touch selection or start a drag under a held finger.
	if event is InputEventMouseMotion and not _from_finger(event):
		if touch_t >= 0 or (touch_armed != "" and (adaptive or event.relative.is_zero_approx())):
			return
	if touch_armed != "" and (event.is_action_pressed("cancel") or event is InputEventKey or (event is InputEventMouse and not _from_finger(event))):
		_clear_touch_choice()
		if event.is_action_pressed("cancel"):
			return
	if event is InputEventMouse and _from_finger(event):
		touch = true
	if game.record_all and event.is_action_pressed("cancel"):
		game.press("record_all")
		return
	if menu != null and (menu.active() or event.is_action_pressed("cancel")):
		if _menu_input(event):
			return
	if event is InputEventMouse and _from_finger(event):
		_touch_input(event)
		return
	if event is InputEventMouse:
		touch = adaptive  # keep phone geometry stable with an external mouse
	if event is InputEventMouseMotion:
		var was := hover
		hover = _hit_at(canvas.get_local_mouse_position())
		if drag_id != "" and not dragging and canvas.get_local_mouse_position().distance_to(drag_from) > 4.0:
			dragging = true
			sfx("gt_hover", 0.8, -8.0)
		if hover != "" and hover != was:
			sfx("gt_hover", randf_range(0.94, 1.08), -12.0)     # a glass tick as the pointer finds a button (10 Dec)
		return
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and drag_id != "":
		# a held patron or spell let go: dropped somewhere if it was carried, otherwise an ordinary click
		var held := drag_id
		var carried := dragging
		drag_id = ""
		dragging = false
		if carried:
			game.drop(held, canvas.get_local_mouse_position())
		elif game.market.is_card(game, held):
			game.market.select_card(game, held, true)
		else:
			sfx(str(game.press_sound(held)) if game.has_method("press_sound") else "click")
			game.press(held)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if game.waymarks.has_route(game) and canvas.get_local_mouse_position().y < 24:
			return  # Inspecting a crystal must never dismiss a hand result.
		var id := _hit_at(canvas.get_local_mouse_position())
		if id != "" and game.has_method("draggable") and game.draggable(id):
			drag_id = id                 # wait for the release: it may be a drag
			drag_from = canvas.get_local_mouse_position()
			dragging = false
			return
		if game.market.is_card(game, id):
			game.market.select_card(game, id, true)
			return
		if id != "":
			# the Gloaming Table's buttons make their own sounds (hit, double, a spell...); the rest a soft tock (10 Dec)
			sfx(str(game.press_sound(id)) if game.has_method("press_sound") else "click")
			game.press(id)
		else:
			game.click()
		return
	# (the right mouse button does nothing here: it used to close the game, and Zachary hit it by accident twice, 9 Dec)
	if event.is_action_pressed("cancel"):
		game.cancel()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		game.key(event.keycode)


# The menus' share of the input; false lets the game have it (Esc where the menus have nothing to say).
var menu_hits: Array = []


func _menu_input(event: InputEvent) -> bool:
	if event.is_action_pressed("cancel"):
		return menu.cancel()
	if event is InputEventMouseMotion and _from_finger(event):
		return true                      # (a finger lights nothing in the menus: a tap is a press)
	if event is InputEventMouseMotion:
		var was := hover
		hover = _menu_hit_at(top.get_local_mouse_position())
		if hover != "" and hover != was:
			sfx("gt_hover", randf_range(0.94, 1.08), -12.0)
		return true
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var id := _menu_hit_at(transform.affine_inverse() * event.position if _from_finger(event) else top.get_local_mouse_position())
		if id != "":
			sfx(menu.press_sound(id))
			menu.press(id)
		return true
	if event is InputEventMouseButton and not event.pressed and _from_finger(event):
		_park()                          # a finger lifted off a menu: nothing stays lit under it
		return true
	if event is InputEventKey and event.pressed and not event.echo:
		return menu.key(event.keycode)
	return true


func _menu_hit_at(p: Vector2) -> String:
	for h in menu_hits:
		if bool(h[2]) and (h[1] as Rect2).has_point(p):
			return str(h[0])
	return ""


# Full-screen popups dim past the safe area. The extra pixel covers rounding
# at fractional scales. Layout and touch targets still use their own bounds.
func modal_bounds(content: Rect2) -> Rect2:
	return backdrop.grow(1.0) if adaptive and backdrop.has_area() else content


func _draw_menus() -> void:
	if menu == null or game == null:
		return
	# the drawing helpers draw on `canvas` and list their buttons in `hits`: point them at the menu layer for now
	var table_canvas := canvas
	var table_hits := hits
	canvas = top
	hits = []
	menu.draw(view, table_hits)
	menu_hits = hits
	canvas = table_canvas
	hits = table_hits


func _hit_at(p: Vector2) -> String:
	for h in hits:
		if bool(h[2]) and (h[1] as Rect2).has_point(p):
			return str(h[0])
	return ""


# ---------------------------------------------------------------- touch (13 Dec, for Android and phones)
# Godot turns each finger into mouse events from the emulation device. Here they get their own rules:
#   tap: presses the button, on the lift (slide off first to change your mind)
#   hold (HOLD_TIME): reads it, the tip shows while the finger stays down, and lifting does nothing.
#                     Slide the held finger to read the next thing.
#   spells, charms and buys: the first tap picks one and shows its tip, Confirm or a second tap uses it
#   patrons, spells and charms can still be carried to the trash or to a new seat
# After a finger lifts, the pointer is parked off the table, so no tip is left showing under it.
const HOLD_TIME := 0.35
const PARK := Vector2(-4000, -4000)
var touch := OS.has_feature("mobile")  # size controls before the first tap
var touch_id := ""              # the button under the finger that is down
var touch_at := Vector2.ZERO
var touch_t := -1.0             # how long the finger has been down; -1 when none is
var touch_reading := false      # held long enough: the tip shows, and lifting does nothing
var touch_armed := ""           # a spell, charm or buy tapped once: tap it again to use it
var choice_phase := ""
var choice_label := ""
var touch_pos := PARK           # where the finger is


static func _from_finger(event: InputEvent) -> bool:
	return event.device == InputEvent.DEVICE_ID_EMULATION


func _clear_touch_choice() -> void:
	if hover == touch_armed:
		hover = ""
	touch_armed = ""
	choice_phase = ""
	choice_label = ""


func _choice_valid() -> bool:
	return touch_armed != "" and game.phase == choice_phase and game.touch_action_label(touch_armed) == choice_label


# "Click" for a mouse, "Tap" for a finger, in the game's how-to lines.
func click_word() -> String:
	return Words.t("Tap" if touch else "Click")


func _pause_shown() -> bool:
	return menu != null and not menu.active() and not str(game.phase) in ["title", "decks", "book"]


func _touch_input(event: InputEventMouse) -> void:
	touch = true
	var p := transform.affine_inverse() * event.position
	if event is InputEventMouseMotion:
		if touch_t < 0.0:
			return
		touch_pos = p
		if drag_id != "" and not dragging and not touch_reading and p.distance_to(drag_from) > 6.0:
			dragging = true                       # carried, not tapped
			touch_reading = false
			hover = ""
			sfx("gt_hover", 0.8, -8.0)
		elif touch_reading:
			var was := hover
			hover = _reading_hit(p)
			if hover != "" and hover != was:
				sfx("gt_hover", randf_range(0.94, 1.08), -12.0)
		return
	if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
		return
	touch_pos = p
	if event.pressed:
		if not view.has_point(p):
			_park()
			return
		touch_t = 0.0
		touch_at = p
		touch_reading = false
		touch_id = _finger_hit(p)
		if touch_id != "touch_pause" and game.waymarks.has_route(game) and p.y < 24:
			touch_id = ""                         # (a crystal being read never dismisses a hand result)
		if touch_id != "" and game.has_method("draggable") and game.draggable(touch_id):
			drag_id = touch_id
			drag_from = p
			dragging = false
		return
	# Ignore a release after a resize, or a press that began outside the safe area.
	if touch_t < 0.0:
		_park()
		return
	if event.is_canceled() or not view.has_point(p):
		touch_t = -1.0
		touch_id = ""
		drag_id = ""
		dragging = false
		touch_reading = false
		hover = touch_armed
		_park()
		return
	var id := touch_id
	var carried := dragging
	var read := touch_reading
	touch_t = -1.0
	touch_id = ""
	drag_id = ""
	dragging = false
	touch_reading = false
	if carried:
		_clear_touch_choice()
		game.drop(id, p)
		_park()
		return
	if read:
		hover = touch_armed
		_park()
		return
	var now := _finger_hit(p)
	if now != "touch_pause" and game.waymarks.has_route(game) and p.y < 24:
		_park()
		return
	if now != id:
		_park()                                   # slid off the button: nothing happens
		return
	if now == "":
		if touch_armed != "":
			_clear_touch_choice()                # a tap on the felt puts a picked spell or buy back
			hover = ""
		else:
			game.click()
		_park()
		return
	if now == "touch_pause":
		_clear_touch_choice()
		sfx("click")
		if not menu.cancel():
			game.cancel()
		_park()
		return
	# Both gestures go through the same validation and press exactly once.
	if now == "touch_confirm" or now == touch_armed:
		if not _choice_valid():
			_clear_touch_choice()
			_park()
			return
		now = touch_armed
	else:
		_clear_touch_choice()
		if game.market.is_card(game, now):
			game.market.select_card(game, now)
		var label: String = game.touch_action_label(now)
		if label != "":
			touch_armed = now
			choice_phase = game.phase
			choice_label = label
			hover = now
			_park()
			sfx("gt_hover", 1.1, -6.0)
			Input.vibrate_handheld(15)
			return
	_clear_touch_choice()
	sfx(str(game.press_sound(now)) if game.has_method("press_sound") else "click")
	game.press(now)
	hover = ""
	_park()


# What a finger at p means: the button under it, or else the nearest one within FINGER_SLOP (13 Dec, Z on the S22:
# "all the buttons are a bit small"). A fingertip is wider than most of the table's buttons, so a near miss counts.
const FINGER_SLOP := 12.0


func _finger_hit(p: Vector2) -> String:
	var id := _hit_at(p)
	if id != "":
		return id
	# A gap or an empty socket must never use a neighbouring Charm.
	if game != null and game.charm_area.has_point(p):
		return ""
	var best_d := FINGER_SLOP
	for h in hits:
		if h[0] in ["touch_pause", "trash_help"]:
			continue  # The whole padded Menu is already live. Keep the adjacent Hunt horn separate.
		var r: Rect2 = h[1]
		if not bool(h[2]):
			if r.has_point(p):
				return ""  # don't redirect a tap on a disabled button to its neighbour
			continue
		if h[0] in ["hit", "stand", "double", "split", "die_ok", "touch_confirm", "market_accept", "market_page", "market_cancel", "reroll", "sell", "leave_shop"] or (h[0] == "skip" and game.phase == "pack"):
			continue  # destructive actions require a tap inside the visible button
		# Do not start an inspection or drag in the space between Split and the bar.
		if h[0] == "seat/0" and game.phase == "turn" and p.x < r.position.x and p.y >= r.position.y and p.y < r.end.y:
			continue
		var d := Vector2(maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0), maxf(maxf(r.position.y - p.y, p.y - r.end.y), 0.0)).length()
		if d <= best_d:
			best_d = d
			id = str(h[0])
	return id


# A spent spell can still be read. This never enables its tap action.
func _reading_hit(p: Vector2) -> String:
	for hit in hits:
		if (hit[1] as Rect2).has_point(p):
			return str(hit[0])
	return _finger_hit(p)


func _touch_hold(delta: float) -> void:
	if touch_t < 0.0:
		return
	touch_t += delta
	if touch_reading or dragging or touch_t < HOLD_TIME:
		return
	touch_reading = true
	hover = _reading_hit(touch_pos)
	Input.vibrate_handheld(20)
	if touch_id != "":
		sfx("gt_hover", 1.0, -10.0)


# Move the pointer off the table, so the game's own "is the pointer here" tips close.
func _park() -> void:
	touch_pos = PARK
	if touch_armed == "":
		hover = ""


# Where the pointer is, in the table's units: the mouse, or the finger (PARK when no finger is down). The game asks
# this, not the viewport, because a lifted finger leaves the mouse where it was.
func pointer() -> Vector2:
	if menu != null and menu.top() == "lesson":
		return PARK
	if touch:
		return touch_pos
	return canvas.get_local_mouse_position()


# ---------------------------------------------------------------- the frame
func _draw_all() -> void:
	hits.clear()
	if game == null:
		return
	if touch_armed != "" and (not _choice_valid() or (menu != null and menu.active())):
		_clear_touch_choice()
	if adaptive:
		if game.phase == "title" and game._opening_node() != null:
			canvas.draw_rect(backdrop, Color.BLACK)
			_place_opening()
			return
		canvas.draw_texture_rect(MobileLayout.SKY, backdrop, false, Color("#8c7eb6"))
	else:
		view = canvas.get_viewport_rect()
	var r := view
	canvas.draw_rect(r, BACK)
	# the case: copper, flush to the window's edges, with 45-degree corners on the cream inside
	canvas.draw_rect(r, COPPER_DARK)
	canvas.draw_rect(r.grow(-1), COPPER)
	canvas.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), COPPER_LIT)
	var inner := r.grow(-4)
	canvas.draw_colored_polygon(cut_rect(inner, 4), CREAM)
	MobileLayout.frame(canvas, view.size, MobileLayout.shop_extra(game.phase, view.size.x))
	# the title row
	var tx := inner.position.x + 8
	if practice:
		txt(Vector2(tx, inner.position.y + 2), "Practice", "strong", OCHRE)
	elif touch and _pause_shown():
		# fingers have no Esc: in a run the name makes way for a button to the pause menu (Z 12 Dec: on-screen
		# buttons for keys). Top left, because the dealer crystals run along the rest of this row.
		preload("res://scripts/table_hud.gd").menu(self)
	elif not game.waymarks.chase_shown(game):
		txt(Vector2(tx, inner.position.y + 2), BRAND, "strong", OCHRE)
		tx += width(BRAND, "strong") + 6
		txt(Vector2(tx, inner.position.y + 5), "|  " + Words.t(SUB), "micro", MUTED)
	if game.phase == "decks":
		var hint: String = "TAP TO CHOOSE   HOLD TO READ" if touch else game.hint()
		txt(Vector2(inner.end.x - 8 - width(hint, "micro"), inner.position.y + 5), hint, "micro", MUTED)
	canvas.draw_rect(Rect2(inner.position.x + 6, inner.position.y + 19, inner.size.x - 12, 1), RULE)
	game.draw(Rect2(inner.position.x + 6, inner.position.y + 23, inner.size.x - 12, inner.size.y - 29))
	game.waymarks.route(game, pointer())


# ---------------------------------------------------------------- drawing helpers for the games
# A rectangle with its corners cut at 45 degrees (the game has no circles).
func cut_rect(r: Rect2, c: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(c, 0), Vector2(r.end.x - c, r.position.y), Vector2(r.end.x, r.position.y + c),
		r.end - Vector2(0, c), Vector2(r.end.x - c, r.end.y), Vector2(r.position.x + c, r.end.y),
		Vector2(r.position.x, r.end.y - c), r.position + Vector2(0, c)])


# The datapad's label, body and strong sheets have soft (anti-aliased) edges, which turn into fuzzy blocks when the
# window blows the 640 x 360 canvas up 3x or 4x (Zachary, 9 Dec: "some of the words are fuzzy hard to read, cards
# a little fuzzy on numbers"). The arcade draws them from hard-edged copies instead: same glyphs and spacing, each
# pixel fully on or off like the micro font's.
const CRISP := {
	"label": preload("res://art/arcade/font_label_crisp.png"),
	"body": preload("res://art/arcade/font_body_crisp.png"),
	"strong": preload("res://art/arcade/font_strong_crisp.png"),
}


# The label sheet is redrawn by hand for the arcade (10 Dec, Zachary: "alot of the text is also still hard to read";
# tools/dev/gloaming_font.py): a 5 x 7 pixel font with real descenders, so it has its own advances.
const LABEL_ADVANCE := [4,2,4,6,6,6,6,2,3,3,6,6,3,5,2,6,6,4,6,6,6,6,6,6,6,6,2,3,5,5,5,6,6,6,6,6,6,6,6,6,6,4,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,3,6,3,6,6,3,6,6,5,6,6,5,6,6,2,4,5,4,6,6,6,6,6,5,5,5,6,6,6,6,6,6,4,2,4,6]


func _advance(font: String, idx: int) -> int:
	if font == "label":
		return int(LABEL_ADVANCE[idx])
	return int(Pad.FONTS[font].advance[idx])


# Text in one of the datapad's bitmap fonts: micro, label, body or strong.
# (text_shadow is set at the top: the fae look always has it)


# Scaled faces retain the original bitmap outlines. Measure and paint with
# the same advances, including when a shop tile itself is being animated.
const BIG_FONTS := {"read": 1.5, "story": 2.0, "headline": 1.5}


func txt(at: Vector2, s: String, font: String, col: Color) -> void:
	if mobile_type != null:
		mobile_type.draw(canvas, at, Words.t(s), font, col, text_shadow)
		return
	var zoom: float = BIG_FONTS.get(font, 1.0)
	if zoom != 1.0:
		font = "strong" if font == "headline" else "label"
		at.y -= 5.0 * (zoom - 1.0) # five blank rows at the top of each glyph
	var f: Dictionary = Pad.FONTS[font]
	var cell := Vector2(f.cw, f.ch) * zoom
	var atlas: Texture2D = CRISP[font] if CRISP.has(font) else Pad.TEXTURES["f_" + font]
	# (Zachary, 10 Dec: "the text is still kinda hard to read everywhere"): in the fae look, light words sit on a
	# one-pixel dark shadow, down and to the right, so they stand off the busy felt and the patterned panels
	if text_shadow and col.get_luminance() > 0.35 and col.a > 0.5:
		var sx := at.x
		var sh := Color(0.03, 0.02, 0.07, 0.9 * col.a)
		for i in s.length():
			var si := clampi(s.unicode_at(i) - 32, 0, 94)
			if si != 0:
				var sa := Rect2((si % 16) * int(f.cw), floori(si / 16.0) * int(f.ch), int(f.cw), int(f.ch))
				canvas.draw_texture_rect_region(atlas, Rect2(Vector2(sx, at.y).round() + Vector2.ONE, cell), sa, sh)
			sx += _advance(font, si) * zoom
	var x := at.x
	for i in s.length():
		var idx := clampi(s.unicode_at(i) - 32, 0, 94)
		if idx != 0:
			var area := Rect2((idx % 16) * int(f.cw), floori(idx / 16.0) * int(f.ch), int(f.cw), int(f.ch))
			canvas.draw_texture_rect_region(atlas, Rect2(Vector2(x, at.y).round(), cell), area, col)
		x += _advance(font, idx) * zoom


func width(s: String, font: String) -> float:
	if mobile_type != null:
		return mobile_type.width(Words.t(s), font)
	var zoom: float = BIG_FONTS.get(font, 1.0)
	if zoom != 1.0:
		font = "strong" if font == "headline" else "label"
	var w := 0.0
	for i in s.length():
		w += _advance(font, clampi(s.unicode_at(i) - 32, 0, 94))
	return w * zoom


func txt_c(center_x: float, y: float, s: String, font: String, col: Color) -> void:
	txt(Vector2(roundf(center_x - width(s, font) / 2.0), y), s, font, col)


# Words wrapped to a width; returns the y under the last row.
func wrap(at: Vector2, w: float, s: String, font: String, col: Color, gap: float = 11.0) -> float:
	var y := at.y
	if mobile_type != null:
		for row in mobile_type.rows(Words.t(s), font, w):
			txt(Vector2(at.x, y), row, font, col)
			y += gap
		return y
	var line := ""
	for word in s.split(" ", false):
		var t: String = word if line == "" else line + " " + word
		if line != "" and width(t, font) > w:
			txt(Vector2(at.x, y), line, font, col)
			y += gap
			line = word
		else:
			line = t
	if line != "":
		txt(Vector2(at.x, y), line, font, col)
		y += gap
	return y


# How many lines wrap() would take for s at width w.
func lines(w: float, s: String, font: String) -> int:
	if mobile_type != null:
		return mobile_type.rows(Words.t(s), font, w).size()
	var n := 0
	var line := ""
	for word in s.split(" ", false):
		var t: String = word if line == "" else line + " " + word
		if line != "" and width(t, font) > w:
			n += 1
			line = word
		else:
			line = t
	return n + (1 if line != "" else 0)


# A cream datapad panel with a lit top edge and a shaded bottom one.
func panel(r: Rect2, hovered: bool = false) -> void:
	var fill: Color = PANEL_HOVER if hovered else PANEL
	canvas.draw_rect(r, EDGE)
	canvas.draw_rect(r.grow(-1), fill)
	canvas.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), HILITE)
	canvas.draw_rect(Rect2(r.position.x + 1, r.end.y - 2, r.size.x - 2, 1), SHADE)


# The dark scope screen the games play on: a faint grid and scanlines inside a recessed frame.
func scope(r: Rect2) -> void:
	canvas.draw_rect(r.grow(2), Color("#1a201c"))
	canvas.draw_rect(r.grow(1), Color("#4b574d"))
	canvas.draw_rect(r, SCREEN)
	var x := r.position.x + 24.0
	while x < r.end.x:
		canvas.draw_rect(Rect2(x, r.position.y, 1, r.size.y), SCREEN_LINE)
		x += 24.0
	var y := r.position.y + 24.0
	while y < r.end.y:
		canvas.draw_rect(Rect2(r.position.x, y, r.size.x, 1), SCREEN_LINE)
		y += 24.0
	y = r.position.y
	while y < r.end.y:
		canvas.draw_rect(Rect2(r.position.x, y, r.size.x, 1), Color(0, 0, 0, 0.12))
		y += 2.0


# A button: orange when it's the main one or under the pointer, grey when it can't be used.
func button(id: String, r: Rect2, label: String, main_one: bool = false, enabled: bool = true) -> void:
	hits.append([id, r, enabled])
	var lit := enabled and (main_one or hover == id)
	canvas.draw_rect(r, BTN_LIT_EDGE if lit else EDGE)
	canvas.draw_rect(r.grow(-1), ORANGE if lit else (PANEL if enabled else BTN_OFF))
	canvas.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), BTN_LIT_TOP if lit else HILITE)
	canvas.draw_rect(Rect2(r.position.x + 1, r.end.y - 2, r.size.x - 2, 1), BTN_LIT_BOT if lit else SHADE)
	var large := touch and id == "touch_pause"
	txt_c(r.get_center().x, r.get_center().y - (10 if large else 6.5), label, "strong" if large else "label", IVORY if lit else (INK if enabled else MUTED))


# A small octagon-ish dot (no circles): a cross of two rects.
func dot(c: Vector2, s: float, col: Color) -> void:
	canvas.draw_rect(Rect2(c.x - s, c.y - s * 0.5, s * 2, s), col)
	canvas.draw_rect(Rect2(c.x - s * 0.5, c.y - s, s, s * 2), col)
