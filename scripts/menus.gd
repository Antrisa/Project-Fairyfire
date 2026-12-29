extends RefCounted
const Words := preload("res://scripts/words.gd")
const UiFrames = preload("res://scripts/ui_frames.gd")
# The standalone game's own screens, drawn over the table by scripts/host.gd in the game's look (the table buttons,
# the fae panels): the main menu under the title, Settings, the pause menu (Esc in a run), a yes/no box and the
# credits. None of them is in Echo Landing; the game script (arcade_cards.gd) knows nothing of them.
#   title     Continue (a saved run), New run, Grimoire, Settings, Credits, Quit
#   pause     Resume, Settings, Save and leave (back to the title, the run kept), Quit to desktop
#   settings  fullscreen or a window, window size, Master / Music / Sounds, the keys
#   credits   who made it, and Godot's licence (its MIT licence asks for the notice)
#   confirm   a question and Yes / No
const TableButtons := preload("res://art/arcade/controls/table_buttons.gd")

const BTN_H := 20.0
const VOL_STEPS := 10

var host                        # scripts/host.gd
var main                        # scripts/main.gd (settings, the saved run, quitting)
var practice = null
var stack: Array = []           # the screens open, the top one last: "pause", "settings", "credits", "confirm"
var ask := ""                   # the confirm box's question
var studio_logo: Texture2D = null  # (kept: loading it each frame draws white)
var finish_trade := {}
var ask_yes: Callable           # ... and what Yes does
var credits_page := 0
var clock := 0.0
var title_in := 0.0             # the main menu's fade in, 0..1
var skip_intro := false         # back from a run: the title, settled, without the opening's long intro (Z, 12 Dec)


func _init(h, m) -> void:
	host = h
	main = m


# Keep the real game, Continue checkpoint, best scores and first-run
# permissions untouched, including while Android saves in the background.
func _start_practice() -> void:
	if practice != null or (top() != "pause" and not title_menu()):
		return
	host.menu_hits.clear()
	practice = host.get_script().new()
	practice.practice = true
	host.add_child(practice)
	practice.touch = host.touch
	practice.game = host.Cards.new(practice)
	practice.menu = self
	practice.main = main
	open("practice")
	practice.game.first_hand.replay(practice.game)


func _in_practice() -> bool:
	return practice != null and not stack.is_empty() and stack.back() == "practice"


func _draw_practice(view: Rect2) -> void:
	practice.touch = host.touch
	practice.view = view
	practice.adaptive = host.adaptive
	practice.mobile_type = host.mobile_type
	practice.backdrop = host.backdrop
	practice.canvas = host.canvas
	practice.hover = host.hover
	practice._draw_all()
	practice.game.first_hand.draw(self, view, practice.hits, practice.game)
	practice.canvas = null


func _guiding() -> bool:
	if _in_practice():
		return true
	return stack.is_empty() and host.game != null and host.game.first_hand.active()


func top() -> String:
	if _guiding():
		return "lesson"
	return "" if stack.is_empty() else str(stack[-1])


# The main menu shows once the title has landed (the opening scene's own "click to play" is hidden for it).
func title_menu() -> bool:
	var g = host.game
	if g == null or str(g.phase) != "title":
		return false
	var op = g.opening if "opening" in g else null
	if op != null and is_instance_valid(op):
		return float(op.time) >= 20.75
	return g._title_time() >= float(g.TITLE_HIT)


# True while a screen of ours is up: the table underneath doesn't take clicks or keys.
func active() -> bool:
	return not stack.is_empty() or title_menu() or _guiding()


# The game stands still under these (not under the main menu: the title keeps playing).
func pausing() -> bool:
	return not stack.is_empty() and host.game != null and str(host.game.phase) != "title"


func update(delta: float) -> void:
	clock += delta
	if _in_practice():
		# Only Sorrel's voice and idle movement advance in this menu.
		practice.game.clock += delta
		practice.game._fx_tick(minf(delta, 0.05))
	var g = host.game
	var op = g.opening if g != null and "opening" in g else null
	if op != null and is_instance_valid(op) and skip_intro:
		skip_intro = false
		if float(op.time) < 20.75:
			op.time = 20.75
			op.get_node("Music").play(20.75)
			op.paused = false
	elif g != null and str(g.phase) != "title":
		skip_intro = false
	if op != null and is_instance_valid(op):
		op.show_prompt = false               # our menu takes the place of the opening's "click to play" (Z, 12 Dec: it flashed first)
		op.show_header = false               # (Z, 12 Dec: no cabinet bar along the top in the standalone)
	title_in = move_toward(title_in, 1.0 if title_menu() else 0.0, delta * 3.0)


func open(screen: String) -> void:
	stack.append(screen)
	if screen == "credits":
		credits_page = 0
	host.hover = ""


func close() -> void:
	if _in_practice():
		host.menu_hits.clear()
		practice.menu = null
		practice.main = null
		practice.queue_free()
		practice = null
	if not stack.is_empty():
		if stack.back() == "confirm":
			finish_trade = {}
			ask_yes = Callable()
		stack.pop_back()
	host.hover = ""


func confirm(question: String, yes: Callable, trade: Dictionary = {}) -> void:
	finish_trade = trade
	ask = question
	ask_yes = yes
	open("confirm")


# ---------------------------------------------------------------- input
# Esc: closes the screen on top; in a run it opens the pause menu; on the title it asks to quit.
func cancel() -> bool:
	if _guiding():
		press("lesson_skip")
		return true
	if not stack.is_empty():
		host.sfx("gt_flip", 1.0, -8.0)
		close()
		return true
	var g = host.game
	if g == null:
		return false
	if str(g.phase) == "title":
		if title_menu() and not main.is_web():     # (no Quit in a browser)
			confirm("Quit Glimmerjack?", main.quit_game)
			return true
		return false
	if str(g.phase) == "book":
		g.press("book_close")
		return true
	if str(g.phase) == "decks":
		return false                     # not a run yet: Esc goes back to the title, as before
	if g._af_busy():
		return false
	host.sfx("gt_flip", 0.9, -6.0)
	open("pause")
	return true


func key(code: int) -> bool:
	if _guiding():
		if code in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER, KEY_RIGHT]:
			press("lesson_next")
		elif code == KEY_LEFT:
			press("lesson_back")
		return true
	if top() == "" and not title_menu():
		return false
	if code == KEY_ENTER or code == KEY_SPACE or code == KEY_KP_ENTER:
		match top():
			"confirm": press("yes")
			"pause": press("resume")
			"": press("continue" if main.saved_run != null else "new")
	return true


func press(id: String) -> void:
	if _in_practice():
		practice.game.first_hand.press(practice.game, id)
		if not practice.game.first_hand.active():
			close()
		return
	if _guiding():
		host.game.first_hand.press(host.game, id)
		return
	var g = host.game
	match id:
		"continue":
			if main.saved_run != null:
				main.continue_run()
		"new":
			if main.saved_run != null:
				confirm("Start a new run? Your saved run will be lost.", main.new_run)
			else:
				main.new_run()
		"practice": _start_practice()
		"grimoire":
			if g != null:
				g._open_book()
		"settings": open("settings")
		"language": open("language")
		"credits": open("credits")
		"privacy": open("privacy")
		"quit":
			confirm("Quit Glimmerjack?", main.quit_game)
		"resume": close()
		"leave":
			stack.clear()
			if g != null:
				g.cancel()               # the run is kept (saved) and the title comes back
		"quit_run":
			confirm(Words.t("Quit?" if OS.has_feature("mobile") else "Quit to desktop?") + Words.t(" Your run is saved at the start of this hand."), main.quit_game)
		"yes":
			var yes := ask_yes
			close()
			if yes.is_valid():
				yes.call()
		"no", "back": close()
		"fullscreen": main.set_fullscreen(true)
		"windowed": main.set_fullscreen(false)
		"scale_down": main.set_window_scale(main.window_scale - 1)
		"scale_up": main.set_window_scale(main.window_scale + 1)
		"credits_next": credits_page = 1 - credits_page
		"reset_save":
			confirm("Reset your save? All wins, decks and stats are lost.", main.reset_save)
		_:
			if id.begins_with("locale/"):
				Words.choose(id.get_slice("/", 1))
				main._save_setting("language", "locale", Words.locale)
				close()
			elif id.begins_with("vol/"):
				var p := id.split("/")
				var which := p[1]
				var v: float = float(main.volumes[which])
				match p[2]:
					"down": v -= 1.0 / VOL_STEPS
					"up": v += 1.0 / VOL_STEPS
					_: v = p[2].to_float() / VOL_STEPS
				main.set_volume(which, snappedf(clampf(v, 0.0, 1.0), 1.0 / VOL_STEPS))


func press_sound(id: String) -> String:
	if id.begins_with("vol/"):
		return "gt_chip"
	return "gt_flip" if id in ["back", "no", "resume", "credits_next"] else "gt_card"


# ---------------------------------------------------------------- drawing
func draw(view: Rect2, table: Array = []) -> void:
	if _in_practice():
		_draw_practice(view)
		return
	if _guiding():
		host.game.first_hand.draw(self, view, table)
		return
	if title_menu() and stack.is_empty():
		_draw_title_menu(view)
	var shade: Rect2 = host.modal_bounds(view)
	for screen in stack:
		host.canvas.draw_rect(shade, Color(0.04, 0.02, 0.08, 0.62))
		if screen == stack[-1]:
			match screen:
				"pause": _draw_pause(view)
				"settings": _draw_settings(view)
				"language": _draw_language(view)
				"credits": _draw_credits(view)
				"privacy": _draw_privacy(view)
				"confirm": _draw_confirm(view)


func _btn(id: String, r: Rect2, caption: String, main_one: bool = false, enabled: bool = true) -> void:
	TableButtons.draw(host, clock, id, Rect2(r.position.round(), r.size), caption, main_one, enabled)


func _box(r: Rect2, heading: String) -> float:
	# Z's window frame, a heading plate behind the title and the gem rule under it (art/arcade/ui)
	if not UiFrames.nine(host.canvas, "window_frame", r):
		host.panel(r)
		host.canvas.draw_rect(r.grow(-3), Color(host.GOLD, 0.35), false, 1.0)
	var hw: float = minf(r.size.x - 24, host.width(heading, "strong") + 48)
	UiFrames.strip(host.canvas, "window_header", Vector2(r.get_center().x - hw / 2.0, r.position.y + 8), hw, 16)
	host.txt_c(r.get_center().x, r.position.y + 8, heading, "strong", host.GOLD)
	if not UiFrames.strip(host.canvas, "window_rule", Vector2(r.position.x + 12, r.position.y + 31), r.size.x - 24, 8):
		host.canvas.draw_rect(Rect2(r.position.x + 12, r.position.y + 30, r.size.x - 24, 1), host.RULE)
	return r.position.y + 38


func _draw_title_menu(view: Rect2) -> void:
	if title_in <= 0.01:
		return
	var has_run: bool = main.saved_run != null
	var w := minf(190, floorf(view.size.x * 0.25)) if host.touch else 118.0
	var gap := 9.0 if host.touch else 6.0
	var x0 := roundf(view.get_center().x - (3 * w + 2 * gap) / 2.0)
	var button_h := BTN_H
	var y := 280.0 + roundf(8.0 * (1.0 - title_in))
	if host.touch:
		y = view.get_center().y + 83
		button_h = minf(46, floorf((view.end.y - y - (25 if has_run else 12)) / 2))
	# (no dark panel behind the buttons: Z, 12 Dec)
	_btn("continue", Rect2(x0, y, w, button_h), "Continue", has_run, has_run)
	_btn("new", Rect2(x0 + w + gap, y, w, button_h), "New run", not has_run)
	_btn("grimoire", Rect2(x0 + 2 * (w + gap), y, w, button_h), "Grimoire")
	y += button_h + (4 if host.touch else 6)
	var secondary := [["practice", "How to play"], ["settings", "Settings"], ["credits", "Credits"]]
	if not main.is_web():
		secondary.append(["quit", "Quit"])
	# Keep the original top row, and line up the outer edges of both rows.
	var end := x0 + 3 * w + 2 * gap
	var step := (3 * w + 3 * gap) / float(secondary.size())
	for i in secondary.size():
		var left := roundf(x0 + i * step)
		var right := minf(end, roundf(x0 + (i + 1) * step) - gap)
		_btn(secondary[i][0], Rect2(left, y, right - left, button_h), secondary[i][1])
	if has_run:
		var s: String = main.saved_run_line()
		if host.touch:
			host.txt_c(view.get_center().x, y + button_h - 1, s, "read", host.IVORY)
		else:
			host.txt_c(view.get_center().x, y + button_h + 6, s, "label", host.MUTED)


func _draw_pause(view: Rect2) -> void:
	var web: bool = main.is_web()        # (no Quit to desktop in a browser)
	var button_h := 40.0 if host.touch else BTN_H
	var step := button_h + 6
	var size := Vector2(220, 60 + step * (4 if web else 5))
	var r := Rect2(view.get_center() - size / 2, size)
	r.position = r.position.round()
	var y := _box(r, "Paused")
	var x := r.position.x + 20
	var w := r.size.x - 40
	_btn("resume", Rect2(x, y, w, button_h), "Resume", true)
	_btn("practice", Rect2(x, y + step, w, button_h), "How to play")
	_btn("settings", Rect2(x, y + 2 * step, w, button_h), "Settings")
	_btn("leave", Rect2(x, y + 3 * step, w, button_h), "Save and leave")
	if not web:
		_btn("quit_run", Rect2(x, y + 4 * step, w, button_h), "Quit" if OS.has_feature("mobile") else "Quit to desktop")
	if not host.touch:
		host.txt_c(r.get_center().x, r.end.y - 18, "ESC RESUME", "micro", host.MUTED)


func _draw_confirm(view: Rect2) -> void:
	if not finish_trade.is_empty():
		preload("res://scripts/card_finishes.gd").draw_trade(self, view, finish_trade, host.touch, false)
		return
	var w := 390.0 if host.touch else 300.0
	var button_h := 38.0 if host.touch else BTN_H
	var face := "read" if host.touch else "label"
	var gap := 17 if host.touch else 11
	var lines: int = host.lines(w - 40, ask, face)
	var r := Rect2(roundf(view.get_center().x - w / 2), 0, w, 38 + lines * gap + 14 + button_h + 14)
	r.position.y = roundf(view.get_center().y - r.size.y / 2)
	var y := _box(r, "Are you sure?")
	y = host.wrap(Vector2(r.position.x + 20, y), w - 40, ask, face, host.INK, gap)
	y += 12
	_btn("yes", Rect2(r.get_center().x - 96, y, 90, button_h), "Yes", true)
	_btn("no", Rect2(r.get_center().x + 6, y, 90, button_h), "No")


func _draw_language(view: Rect2) -> void:
	var r := Rect2(view.get_center().round() - Vector2(128, 137), Vector2(256, 274))
	var y := _box(r, "Language / Idioma")
	for i in Words.CODES.size():
		var code: String = Words.CODES[i]
		_btn("locale/" + code, Rect2(r.position.x + 20, y, 216, 38), Words.NAMES[i], code == Words.locale)
		y += 45
	_btn("back", Rect2(r.get_center().x - 65, y + 6, 130, 36), "Back")


func _draw_settings(view: Rect2) -> void:
	var r := Rect2(view.get_center() - Vector2(264, 150), Vector2(528, 300))
	r.position = r.position.round()
	var y := _box(r, "Settings")
	var button_h := 30.0 if host.touch else BTN_H
	var lx := r.position.x + 20
	var cx := r.position.x + 130
	var face := "read" if host.adaptive else "label"
	if host.adaptive:
		host.txt(Vector2(lx, y + 4), "Language", face, host.INK)
		_btn("language", Rect2(cx, y, 194, 36), Words.native_name(), true)
		y += 52
		button_h = 36
	else:
		# display
		host.txt(Vector2(lx, y + 4), "Display", "label", host.INK)
		_btn("fullscreen", Rect2(cx, y, 94, button_h), "Fullscreen", main.fullscreen)
		_btn("windowed", Rect2(cx + 100, y, 94, button_h), "Window", not main.fullscreen)
		y += button_h + 8
		if main.is_web():                    # (in a browser the page sets the size)
			host.txt(Vector2(lx, y + 4), "Window size", "label", host.MUTED)
			host.txt(Vector2(cx, y + 4), "Set by your browser", "label", host.MUTED)
			y += 34
		else:
			host.txt(Vector2(lx, y + 4), "Window size", "label", host.INK if not main.fullscreen else host.MUTED)
			var can: bool = not main.fullscreen
			_btn("scale_down", Rect2(cx, y, 40, button_h), "-", false, can and main.window_scale > 1)
			var size_s := "%dx   %d x %d" % [main.window_scale, 640 * main.window_scale, 360 * main.window_scale]
			host.txt_c(cx + 97, y + 4, size_s, "label", host.INK if can else host.MUTED)
			_btn("scale_up", Rect2(cx + 154, y, 40, button_h), "+", false, can and main.window_scale < main.max_window_scale())
			y += button_h + 14
	# sound
	for row in [["master", "Master volume"], ["music", "Music"], ["sounds", "Sounds"]]:
		var which: String = row[0]
		host.txt(Vector2(lx, y + 4), str(row[1]), face, host.INK)
		_btn("vol/%s/down" % which, Rect2(cx, y, 40, button_h), "-", false, float(main.volumes[which]) > 0.001)
		var on := roundi(float(main.volumes[which]) * VOL_STEPS)
		var bx := cx + 46
		for i in VOL_STEPS:
			var cell := Rect2(bx + i * 10, y + button_h / 2 - 7, 8, 14)
			host.hits.append(["vol/%s/%d" % [which, i + 1], Rect2(cell.position.x - 1, y, 10, button_h), true])
			var lit := i < on
			var over: bool = host.hover == "vol/%s/%d" % [which, i + 1]
			if not UiFrames.cell(host.canvas, "slider_pips", cell, 2 if over else (1 if lit else 0)):
				host.canvas.draw_rect(cell, host.EDGE)
				host.canvas.draw_rect(cell.grow(-1), host.GOLD if lit else host.BTN_OFF)
				if over:
					host.canvas.draw_rect(cell, host.IVORY, false, 1.0)
		_btn("vol/%s/up" % which, Rect2(cx + 154, y, 40, button_h), "+", false, float(main.volumes[which]) < 0.999)
		host.txt(Vector2(cx + 202, y + 4), "%d%%" % roundi(float(main.volumes[which]) * 100), face, host.MUTED)
		y += button_h + 6
	# the keys, on the right
	var kx := r.position.x + 386
	var ky := r.position.y + 38
	if host.touch:
		host.txt(Vector2(kx, ky), "Touch", face, host.GOLD)
		host.wrap(Vector2(kx, ky + 22), 124, "Hold to read. Tap a spell or purchase, then tap it again or press Confirm. Tap empty felt to cancel.", face, host.INK, 17)
	else:
		_draw_keys(kx, ky)
	_btn("back", Rect2(r.get_center().x - 50, r.end.y - 10 - button_h, 100, button_h), "Back", true)
	if host.adaptive:
		_btn("privacy", Rect2(r.end.x - 154, r.end.y - 10 - button_h, 134, button_h), "Privacy policy")
	if title_menu():                     # (only from the title, not in the middle of a run)
		_btn("reset_save", Rect2(r.position.x + 20, r.end.y - 10 - button_h, 100, button_h), "Reset save")


func _draw_keys(kx: float, ky: float) -> void:
	host.txt(Vector2(kx, ky), "Keys", "label", host.GOLD)
	ky += 14
	for k in [["H", "Hit"], ["S", "End turn"], ["D", "Double"], ["P", "Split"], [host.game.spell_keys(), "Spells"], ["Esc", "Pause"],
			["M", "Music on/off"], ["F11", "Fullscreen"]]:
		host.txt(Vector2(kx, ky), str(k[0]), "label", host.INK)
		host.txt(Vector2(kx + 34, ky), str(k[1]), "label", host.MUTED)
		ky += 12


func _draw_credits(view: Rect2) -> void:
	var r := Rect2(view.get_center() - Vector2(260, 158), Vector2(520, 316))
	r.position = r.position.round()
	var button_h := 30.0 if host.touch else BTN_H
	var y := _box(r, "Zauberfest Studios" if credits_page == 0 else "Licences")
	var x := r.position.x + 24
	var w := r.size.x - 48
	if credits_page == 0:
		# the studio's label on the left (Z's ZAUBERFEST pack, at its own pixel size), the credits on the right
		if studio_logo == null:
			studio_logo = load("res://art/arcade/ui/zauberfest_label.png")
		var col_x := r.get_center().x
		if studio_logo != null:
			var lw: float = studio_logo.get_width()
			var lh: float = studio_logo.get_height()
			host.canvas.draw_texture(studio_logo, Vector2(r.position.x + 18, roundf(y + (r.end.y - 40 - y - lh) / 2.0)))
			col_x = roundf((r.position.x + 18 + lw + r.end.x) / 2.0)
		var rows_h := 0
		for row in main.CREDITS:
			rows_h += (12 if str(row[0]) != "" else 0) + 11 * row[1].size() + 7
		y = roundf(y + (r.end.y - 40 - y - rows_h) / 2.0)
		for row in main.CREDITS:
			if str(row[0]) != "":
				host.txt_c(col_x, y, str(row[0]), "label", host.GOLD)
				y += 12
			for line in row[1]:
				host.txt_c(col_x, y, str(line), "label", host.INK)
				y += 11
			y += 7
	else:
		host.txt(Vector2(x, y), "This game uses Godot Engine (godotengine.org/license).", "label", host.INK)
		y += 15
		var text := Engine.get_license_text().replace("\n\n", " \n ").replace("\n", " ")
		for para in text.split(" \n ", false):
			y = host.wrap(Vector2(x, y), w, para.strip_edges(), "micro", host.MUTED, 9.0) + 3
	_btn("credits_next", Rect2(r.position.x + 20, r.end.y - 10 - button_h, 100, button_h), "Licences" if credits_page == 0 else "Credits")
	_btn("back", Rect2(r.end.x - 120, r.end.y - 10 - button_h, 100, button_h), "Back", true)


const PRIVACY := [
	"Glimmerjack runs offline with no account, ads or analytics. ZAUBERFEST Studios does not collect or share personal data through this game.",
	"Your progress, backup save and settings stay in the app’s private storage until replaced or deleted. To erase all three, clear app storage or uninstall the game. Reset save keeps a backup.",
	"Taps use vibration. Google Play handles downloads separately.",
]

func _draw_privacy(view: Rect2) -> void:
	var w := minf(520, view.size.x - 72)
	var lines := 0
	for paragraph in PRIVACY:
		lines += host.lines(w, paragraph, "read")
	var gap := minf(19.0, floorf((view.size.y - 158) / maxf(1, lines)))
	var size := Vector2(w + 44, lines * gap + 141)
	var r := Rect2((view.get_center() - size / 2.0).round(), size)
	var y := _box(r, "Privacy policy")
	var x := r.position.x + 22
	for paragraph in PRIVACY:
		y = host.wrap(Vector2(x, y), w, paragraph, "read", host.INK, gap) + 7
	host.txt(Vector2(x, y), "Privacy questions   zauberfest.studios@gmail.com", "read", host.TEAL)
	_btn("back", Rect2(r.get_center().x - 66, r.end.y - 46, 132, 34), "Back", true)
