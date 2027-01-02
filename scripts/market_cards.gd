extends RefCounted
const Words := preload("res://scripts/words.gd")
# The shop, dealer reward, sweep and pack all share one set of display and input
# rules. The table still owns the offers and validates every transaction.
const Feast := preload("res://scripts/patron_feast.gd")
const Buttons := preload("res://art/arcade/controls/table_buttons.gd")
const Frame := preload("res://scripts/ui_frames.gd")
const PatronMotion := preload("res://scripts/patron_motion.gd")
const SKY := preload("res://art/arcade/title/sky.png")
const VALLEY := preload("res://art/arcade/title/valley.png")
const HILL := preload("res://art/arcade/title/hill.png")
const FIR := preload("res://art/arcade/title/trees_back.png")
const TREES := preload("res://art/arcade/title/trees_front.png")
const GROVE := preload("res://art/arcade/flourish/grove.png")
const LAMP := preload("res://art/arcade/title/lantern.png")
const WINGS := preload("res://art/arcade/title/wings.png")
const GOLD := Color("#ffdb86")
const LIGHT := Color("#fff1c7")
const INK := Color("#f1ebff")
const MINT := Color("#8eebd6")
const WARN := Color("#ff9ba9")
const NIGHT := Color("#110d20")
const PREFIX := {"shop":"buy", "pack":"pack", "reward":"offer", "sweep":"sweep"}
const BURST := 0.62
# These strips animate once on focus and return to their resting tile.
const CHARM_STRIPS := ["charm/false_trail", "charm/even", "charm/odd"]
const HARE_FRAMES := [0, 1, 2, 3, 4, 5, 7, 1, 0, 8, 9, 10, 11, 12, 13, 0]

var focus := -1
var pinned := false
var started := -100.0
var page := 0
var page_count := 1
var action := ""
var shown := ""
var _session := ""
var _over := ""
var _art := {}


func active(g) -> bool:
	return PREFIX.has(g.phase)


func _offers(g) -> Array:
	match g.phase:
		"shop":
			var options := []
			for item in g.shop_items:
				options.append("%s/%s" % [item.kind, item.id])
			return options
		"pack": return g.pack_choices
		"reward": return g.offers
		"sweep": return ["pack/charm", "pack/patron", "pack/spell"]
	return []


func _index(g, id: String) -> int:
	if active(g) and id.begins_with(str(PREFIX[g.phase]) + "/") and id.get_slice("/", 1).is_valid_int():
		return id.get_slice("/", 1).to_int()
	return -1


func is_card(g, id: String) -> bool:
	var i := _index(g, id)
	return i >= 0 and i < _offers(g).size()


func touch_label(g, id: String) -> String:
	var i := _index(g, id)
	var offers := _offers(g)
	if i < 0 or i >= offers.size() or not _revealed(g, i) or not _can(g, i, offers[i]):
		return ""
	var price := int(g.shop_items[i].price) if g.phase == "shop" else 0
	return "%s:%s:%d" % [id, offers[i], price]


func _sold(g, i: int) -> bool:
	return g.phase == "shop" and bool(g.shop_items[i].sold)


func _can(g, i: int, o: String) -> bool:
	if o == "charm/false_trail": return g._held_used() < g._charm_slots()
	if g.phase == "shop":
		return g._can_buy(g.shop_items[i])
	if o.begins_with("patron/"):
		return g._seats_used() < g.seats and not g._owns_patron(o.substr(7))
	return true


func _revealed(g, i: int) -> bool:
	if g.phase == "pack":
		return g.clock - g.pack_at >= g.PACK_BURST + i * 0.13 + 0.34
	if g.phase == "reward":
		return g.clock - g.offer_at >= 0.39 + i * 0.13
	return true


func _select(g, i: int, animate: bool) -> void:
	if focus != i:
		page = 0
		focus = i
	if animate:
		started = g.clock


# A mouse click pins the card so travelling to the button cannot change the
# purchase. The second click, the button and a valid drop use the same path.
func select_card(g, id: String, again := false) -> void:
	if not is_card(g, id):
		return
	var i := _index(g, id)
	if not _revealed(g, i) or _sold(g, i):
		return
	g.sell_what = ""
	if again and pinned and focus == i:
		commit(g, id)
		return
	pinned = true
	_select(g, i, true)


func commit(g, id: String) -> void:
	var i := _index(g, id)
	var offers := _offers(g)
	if i < 0 or i >= offers.size() or not _revealed(g, i) or not _can(g, i, offers[i]):
		return
	if id != action or i != focus or shown != offers[i] or g.sell_what != "":
		return
	action = ""
	pinned = false
	g.press(id)


func unpin() -> void:
	pinned = false
	_over = ""


func _destination(g, o: String) -> Rect2:
	if o.begins_with("patron/"):
		return g.seat_row
	if o.begins_with("spell/") and g._spells_used() < g.max_spells:
		return Rect2(g.side_at.position + Vector2(6, 68), Vector2(g.side_at.size.x - 12, g.held_y - g.side_at.position.y - 68))
	if o.begins_with("charm/") and g._held_used() < g._charm_slots():
		return g.charm_area.grow(2)
	return Rect2()


func can_drag(g, id: String) -> bool:
	var i := _index(g, id)
	if i < 0 or g.host.touch or g.deck_view or not _revealed(g, i):
		return false
	var list := _offers(g)
	return i < list.size() and _can(g, i, list[i]) and _destination(g, list[i]).has_area()


func drop(g, id: String, at: Vector2) -> void:
	if can_drag(g, id) and _destination(g, shown).has_point(at):
		commit(g, id)


func carried(g, id: String, at: Vector2) -> void:
	if not can_drag(g, id) or id != action:
		return
	var h = g.host
	var target := _destination(g, shown)
	var colour := LIGHT if target.has_point(at) else MINT
	h.canvas.draw_rect(target.grow(2), Color(colour, 0.15))
	h.canvas.draw_rect(target.grow(2), colour, false, 1)
	if shown.begins_with("patron/"):
		var print_box := Rect2(at.round() - Vector2(25, 35), Vector2(50, 70))
		_plate(h, print_box.grow(2), colour, 3)
		g._draw_print(shown.substr(7), print_box, colour, 0.0, PatronMotion.DETAIL)
		return
	var box := Rect2(at.round() - Vector2(31, 27), Vector2(62, 54))
	_plate(h, box.grow(2), colour, 3)
	art_window(g, shown, box, g._kind_colour(shown), 0.0)


func _plate(h, r: Rect2, colour: Color, cut := 4.0) -> void:
	h.canvas.draw_colored_polygon(h.cut_rect(r.grow(1), cut), NIGHT)
	h.canvas.draw_colored_polygon(h.cut_rect(r, cut), colour)
	h.canvas.draw_colored_polygon(h.cut_rect(r.grow(-1), cut), NIGHT)


func _star(cv: CanvasItem, at: Vector2, r: int, colour: Color) -> void:
	at = at.round()
	cv.draw_rect(Rect2(at - Vector2(r, 0), Vector2(2 * r + 1, 1)), colour)
	cv.draw_rect(Rect2(at - Vector2(0, r), Vector2(1, 2 * r + 1)), colour)
	if r >= 3:
		cv.draw_rect(Rect2(at - Vector2.ONE, Vector2(3, 3)), colour)


func _glow(cv: CanvasItem, at: Vector2, radius: float, colour: Color) -> void:
	for i in range(6, 0, -1):
		cv.draw_circle(at, radius * i / 6.0, Color(colour, colour.a * (7 - i) / 21.0))


func _forest(g, f: Rect2) -> void:
	var cv: CanvasItem = g.host.canvas
	cv.draw_rect(f.grow(2), NIGHT)
	cv.draw_rect(f.grow(1), Color("#7958a1"))
	cv.draw_texture_rect(SKY, f, false)
	var mid := f.get_center()
	_glow(cv, mid - Vector2(0, 32), 125.0, Color("#c778c024"))
	for i in 76:
		# The game RNG is reserved for the deck, dealer and shop rolls.
		var p := f.position + Vector2(4 + (i * 131) % int(f.size.x - 8), 3 + (i * i * 73 + 11 * i) % 168)
		if p.y < f.position.y + 48 and absf(p.x - mid.x) < 125:
			continue
		var ink := Color(GOLD if i % 3 == 0 else INK, 0.55 + 0.25 * sin(g.clock * 1.7 + i))
		_star(cv, p, 2 if i % 9 == 0 else 0, ink)
	cv.draw_texture_rect(VALLEY, Rect2(f.position + Vector2(0, 127), Vector2(f.size.x, 81)), false)
	cv.draw_texture_rect(HILL, Rect2(f.position + Vector2(0, 139), Vector2(f.size.x, 144)), false)
	cv.draw_texture_rect(FIR, Rect2(f.position + Vector2(0, 122), Vector2(f.size.x, 106)), false)
	cv.draw_texture_rect(TREES, Rect2(f.position + Vector2(0, 135), Vector2(f.size.x, 110)), false)
	cv.draw_rect(Rect2(f.position.x, f.end.y - 87, f.size.x, 87), Color("#100c1b"))
	cv.draw_texture_rect(GROVE, f, false)
	# The painted mushrooms should not show through either navigation button.
	cv.draw_rect(Rect2(f.position.x + 1, f.end.y - 69, f.size.x - 2, 68), Color("#100c1b"))
	for x in [f.position.x + 50, f.end.x - 50]:
		var p := Vector2(x, f.position.y + 31)
		cv.draw_rect(Rect2(p - Vector2(1, 31), Vector2(2, 21)), Color("#80513b"))
		for j in 5:
			cv.draw_rect(Rect2(p - Vector2(1, 30 - 4 * j), Vector2(2, 1)), GOLD)
		_glow(cv, p, 35.0, Color(1.0, 0.55, 0.21, 0.60 + 0.1 * sin(g.clock * 2.0)))
		cv.draw_texture_rect(LAMP, Rect2(p - Vector2(8, 14), Vector2(17, 28)), false)
		_star(cv, p, 2, Color("#fffccb"))


func _fit(h, s: String, width: float, face := "strong") -> String:
	for key in [face, "body", "label", "micro"]:
		if h.width(s, key) <= width:
			return key
	return "micro"


func _header(g, f: Rect2) -> void:
	var h = g.host
	var title := "THE MOONLIT MARKET"
	var hint := ""
	match g.phase:
		"reward":
			title = Words.t("DEALER BEATEN")
			hint = Words.t("Choose one reward")
		"pack":
			title = Words.t(g.PACKS[g.pack_kind][0]).to_upper()
			var kind := str(g.pack_kind).trim_prefix("mega_").capitalize()
			hint = "Keep %d %s%s" % [mini(g.pack_left, g.pack_choices.size()), kind, "s" if g.pack_left > 1 and g.pack_choices.size() > 1 else ""]
			if Words.locale != "en":
				hint = Words.t("Choose %d") % mini(g.pack_left, g.pack_choices.size())
			if g.pack_kind.ends_with("patron") and g._seats_used() >= g.seats:
				hint += Words.t("   /   Select a seated Patron to sell")
			elif g.pack_kind.ends_with("spell") and g._spells_used() >= g.max_spells:
				hint += Words.t("   /   Sell or replace a spell")
		"sweep":
			title = Words.t("CLEAN SWEEP") if g.boss != "mid" else Words.t("BOSS BEATEN")
			hint = Words.t("+%d gold   /   Choose a free pack") % g.sweep_gold
			if g._trail_possible(): hint = Words.t("+%d gold   /   The Charm pack includes False Trail (+8 deals)") % g.sweep_gold
		"shop":
			if g.house_broken:
				hint = Words.t("Free Play %d    /    Purse %d    /    Low %d") % [g.fp_depth + 1, g._next_free_purse(), g._next_low_bet()]
			elif g.dealer == "sorrel" and not h.best.has("cards_tip_market_done"):
				hint = Words.t("Sorrel: Patrons help every hand. Open packs for spells and charms.")
			else:
				hint = Words.t("Next Low %d   /   Select a Patron or spell to sell") % g._next_low_bet()
	var warning := false
	if g.phase == "shop":
		var cost: int = int(g.shop_items[focus].price) if focus >= 0 and focus < g.shop_items.size() and not _sold(g, focus) else 0
		if not g._can_reach_bet():
			hint = Words.t("Sell to cover the next bet. Low is %d.") % g._next_low_bet()
			warning = true
		elif not g._market_allows(cost) or not g._market_allows(g._reroll_price()):
			hint = g._market_warning()
			warning = true
		elif g.dealer == "sorrel" and not h.best.has("cards_tip_market_done"):
			hint = Words.t("Low %d   /   Select a Patron or spell to sell") % g._next_low_bet()
	var face := _fit(h, title, f.size.x - 166, "title")
	var c := Vector2(f.get_center().x, f.position.y + 18)
	var half: float = ceilf(h.width(title, face) * 0.5)
	for side in [-1, 1]:
		var at := c + Vector2(side * (half + 18), 0)
		h.canvas.draw_texture_rect_region(WINGS, Rect2(at - Vector2(11, 10), Vector2(22, 20)), Rect2(0 if side == -1 else 229, 0, 51, 47))
	h.txt_c(c.x, c.y - 11 if face == "title" else c.y - 8, title, face, GOLD)
	h.txt_c(c.x, f.position.y + 31, hint, _fit(h, hint, f.size.x - 126, "body"), WARN if warning else INK)


func _texture(g, key: String) -> Texture2D:
	if not _art.has(key):
		_art[key] = g._texture("res://art/arcade/%s.png" % key)
	return _art[key]


func _gleam(cv: CanvasItem, p: Vector2, t: float, col: Color) -> void:
	var v := sin(PI * clampf(t, 0.0, 1.0))
	if v > 0.05:
		_glow(cv, p, 7, Color(col, 0.4 * v))
		_star(cv, p, roundi(3.0 * v), Color(col, v))


# A single reaction on focus. Use the authored sprite strip when available.
# The other pieces get a small accent in the illustration's own coordinates.
func accent(cv: CanvasItem, box: Rect2, o: String, t: float, colour: Color) -> void:
	var a := box.position
	var k := box.size / Vector2(60, 52)
	var pulse := sin(t * PI)
	match o:
		"patron/harper", "patron/horn", "patron/wren":
			if o == "patron/harper":
				for j in 7:
					var x: float = [20, 24, 28, 33, 37, 40, 43][j]
					var u := clampf((t - 0.052 * j) / 0.52, 0.0, 1.0)
					var top := a + Vector2(x, 10 + 0.27 * x) * k
					var bot := a + Vector2(x, 58 - 0.7 * x) * k
					var mid := top.lerp(bot, 0.5) + Vector2(sin(TAU * u), 0)
					cv.draw_polyline(PackedVector2Array([top, mid, bot]), Color(LIGHT, sin(PI * u)), 1)
					_gleam(cv, mid, (t - 0.06 * j) / 0.4, GOLD)
			for j in 2:
				var u := clampf((t - 0.25 * j) / 0.72, 0.0, 1.0)
				var x := 7 if o == "patron/wren" else 49
				var p := (a + Vector2(x + 4 * j + 2 * sin(u * PI), 16 + 6 * j - 10 * u) * k).round()
				var ink := Color(GOLD if j == 0 else LIGHT, sin(PI * u))
				cv.draw_rect(Rect2(p, Vector2(1, 6)), ink)
				cv.draw_rect(Rect2(p + Vector2(-2, 4), Vector2(3, 2)), ink)
				cv.draw_rect(Rect2(p, Vector2(3, 2)), ink)
		"patron/brownie", "patron/wisp":
			for j in 3:
				var u := clampf((t - j * 0.12) / 0.75, 0.0, 1.0)
				var p := Vector2(9 + j * 6, 39) if o == "patron/brownie" else Vector2(24 + 6 * j, 22)
				for m in 9:
					var b := a + (p + Vector2(sin(0.72 * m - 5 * u) * 1.5, -7 * u - m)) * k
					cv.draw_rect(Rect2(b.round(), k.ceil()), Color("#c6f2ff", sin(u * PI) * (1 - m / 12.0)))
		"patron/fox":
			var p := (a + Vector2(50 + 5 * sin(t * TAU), 5 + 24 * t) * k).round()
			cv.draw_rect(Rect2(p - Vector2(3, 1), Vector2(7, 3)), Color("#f16030", pulse))
			cv.draw_rect(Rect2(p - Vector2(1, 3), Vector2(3, 6)), Color("#ff9b50", pulse))
			cv.draw_rect(Rect2(p, Vector2(1, 5)), Color(LIGHT, pulse))
		"patron/hobgoblin":
			var c := a + Vector2(48 + 4 * t, 32 - 60 * t * (1 - t)) * k
			var w := roundf(2.8 * absf(cos(t * TAU)))
			cv.draw_rect(Rect2(c.round() - Vector2(w + 1, 2), Vector2(2 * w + 3, 5)), Color("#c9671d", pulse))
			cv.draw_rect(Rect2(c.round() - Vector2(w, 3), Vector2(2 * w + 1, 6)), Color(GOLD, pulse))
			_gleam(cv, c - Vector2(0, 3), (t - 0.23) / 0.5, LIGHT)
		"patron/moonhare":
			_gleam(cv, a + Vector2(50, 7) * k, (t - 0.18) / 0.66, GOLD)
			_gleam(cv, a + Vector2(41, 30) * k, (t - 0.48) / 0.5, LIGHT)
		_:
			var dots := [Vector2(12, 30), Vector2(30, 11), Vector2(48, 26)]
			if o == "patron/moth":
				dots = [Vector2(14, 31), Vector2(30, 14), Vector2(44, 31)]
			elif o == "patron/owl":
				dots = [Vector2(55, 8), Vector2(22, 17), Vector2(42, 17)]
			elif o.begins_with("spell/"):
				dots = [Vector2(39, 23), Vector2(46, 15), Vector2(52, 32)]
			for j in dots.size():
				_gleam(cv, a + Vector2(dots[j]) * k, (t - 0.22 * j) / 0.54, LIGHT if j == 1 else colour.lightened(0.42))


func art_window(g, o: String, r: Rect2, colour: Color, beat: float) -> void:
	var cv: CanvasItem = g.host.canvas
	var portrait := o.begins_with("patron/")
	var key := o.replace("/", "_").replace("pack_mega_", "pack_")
	var path := ("patrons/%s_big" % o.substr(7)) if portrait else ("tiles/" + key)
	var tex := _texture(g, path)
	var frame := 0
	var motion := ""
	if beat > 0.0 and beat < 1.0:
		if o in CHARM_STRIPS:
			motion = "shop_motion/" + key
			frame = clampi(floori(beat * 16), 0, 15)
		elif o == "patron/moonhare":
			motion = "patrons/moonhare_idle_big"
			frame = HARE_FRAMES[int(beat * HARE_FRAMES.size())]
		elif o.begins_with("wager/") or o.begins_with("pack/") or o == "gold":
			motion = ("wager_motion/" if o.begins_with("wager/") else "shop_motion/") + key
			frame = roundi(6 * (1.0 - absf(beat * 2.0 - 1.0)))
	if not motion.is_empty():
		var strip := _texture(g, motion)
		if strip != null:
			tex = strip
		else:
			frame = 0
	cv.draw_rect(r.grow(1), colour)
	cv.draw_rect(r, Color("#100b21"))
	var src := Rect2(60 * frame, 0, 60, 52) if portrait else Rect2(0, 58 * frame, 118, 58)
	var dst_size := (src.size * minf(r.size.x / src.size.x, r.size.y / src.size.y)).round()
	var dst := Rect2((r.get_center() - dst_size * 0.5).round(), dst_size)
	if tex != null:
		cv.draw_texture_rect_region(tex, dst, src)
	else:
		g._tile_art(o, r)
	var space := floorf((r.size.y - dst.size.y) * 0.5)
	if space >= 6:
		for y in [r.position.y, dst.end.y]:
			var mid := Vector2(r.get_center().x, y + floorf(space * 0.5))
			cv.draw_rect(Rect2(r.position.x, y, r.size.x, space), Color(colour, 0.14))
			for d in [-1, 1]:
				cv.draw_rect(Rect2(mid + Vector2(9 if d == 1 else 9 - r.size.x / 2, 0), Vector2(r.size.x / 2 - 18, 1)), Color(colour, 0.66))
				_star(cv, mid + Vector2(d * (r.size.x / 2 - 5), 0), 1, colour)
			_star(cv, mid, 2, colour)
	if beat > 0.0 and beat < 1.0 and o not in CHARM_STRIPS:
		accent(cv, dst, o, beat, colour)


func _coin(h, p: Vector2) -> void:
	h.canvas.draw_colored_polygon(h.cut_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), 3), Color("#be6a29"))
	h.canvas.draw_colored_polygon(h.cut_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), 2), GOLD)
	h.canvas.draw_rect(Rect2(p - Vector2(3, 2), Vector2(6, 5)), Color("#f69929"))
	_star(h.canvas, p, 2, LIGHT)


func _card(g, r: Rect2, i: int, o: String, selected: bool) -> void:
	var h = g.host
	var cv: CanvasItem = h.canvas
	var d: Array = g._describe(o)
	var colour: Color = g._kind_colour(o).lightened(0.24)
	var mid := r.get_center()
	var sold := _sold(g, i)
	var lit := selected and not sold
	var duration := 0.96 if o in CHARM_STRIPS else BURST
	if o.begins_with("patron/"):
		duration = PatronMotion.SPAN
	var beat := clampf((g.clock - started) / duration, 0.0, 1.0) if lit else 0.0
	cv.draw_colored_polygon(h.cut_rect(Rect2(r.position + Vector2(2, 5), r.size), 6), Color("#090517bb"))
	if lit:
		for k in range(6, 0, -1):
			cv.draw_colored_polygon(h.cut_rect(r.grow(k), 7), Color(GOLD, 0.03 + 0.02 * (6 - k)))
		_plate(h, r.grow(3), GOLD, 7)
	_plate(h, r, LIGHT if lit else colour, 6)
	if o.begins_with("patron/"):
		var inside := r.grow(-4)
		if g.phase == "shop":
			inside.size.y -= 3
		g._draw_print(o.substr(7), inside, colour, beat, PatronMotion.OFFER)
		if g.phase == "shop" and g._rental(g.shop_items[i]):
			g._rent_badge(r.position + Vector2(2, 2), 2)
	else:
		var top := Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 15))
		cv.draw_colored_polygon(h.cut_rect(top, 3), Color(colour, 0.25))
		var kind := str(d[0])
		if g.phase == "shop" and g._rental(g.shop_items[i]):
			kind = Words.t("RENTAL")
		h.txt_c(mid.x, top.position.y + 1, kind, _fit(h, kind, r.size.x - 14, "label"), WARN if kind == Words.t("RENTAL") else colour)
		var name_h := 26 if r.size.y >= 113 else 23
		if g.phase == "shop" and h.width(str(d[1]),"micro") > r.size.x - 6: name_h = 30
		var window := Rect2(r.position + Vector2(4, 19), r.size - Vector2(8, 19 + name_h))
		art_window(g, o, window, colour, beat)
		var caption := str(d[1])
		var face := _fit(h, caption, r.size.x - 6)
		var gap := 16 if face == "strong" else (14 if face == "body" else 12)
		var ty := window.end.y + floorf((name_h - gap) * 0.5) - (1 if g.phase == "shop" else 0)
		if h.width(caption, face) > r.size.x - 6:
			var words := _wrap(h, caption, "micro", r.size.x - 6)
			for k in mini(2, words.size()):
				h.txt_c(mid.x, window.end.y + 1 + k * 10, words[k], "micro", INK)
		else:
			h.txt_c(mid.x, ty, caption, face, GOLD if lit else INK)
	for x in [r.position.x + 3, r.end.x - 4]:
		for y in [r.position.y + 3, r.end.y - 4]:
			_star(cv, Vector2(x, y), 1, LIGHT if lit else colour)
	if g.phase == "shop" and not sold:
		var price := str(g.shop_items[i].price)
		var chip := Rect2(roundf(mid.x - 21), r.end.y - 3, 42, 16)
		_plate(h, chip, GOLD if lit else colour, 3)
		_coin(h, chip.position + Vector2(12, 8))
		h.txt_c(chip.position.x + 28, chip.position.y, price, "body", WARN if not g._market_allows(int(price)) else GOLD)
	if lit:
		_star(cv, r.position + Vector2(1, 0), 3, LIGHT)
		_star(cv, r.end - Vector2.ONE, 3, LIGHT)
	if sold:
		cv.draw_colored_polygon(h.cut_rect(r, 6), Color("#100a20bc"))
		_plate(h, Rect2(mid - Vector2(25, 11), Vector2(50, 22)), h.MUTED, 3)
		h.txt_c(mid.x, mid.y - 8, "SOLD", "strong", h.MUTED)


# Measure against the same face used to draw. A run without spaces can break
# between characters. Long effects get pages rather than a smaller illustration.
func _wrap(h, s: String, face: String, width: float) -> Array[String]:
	if Words.locale != "en":
		return h.typeface.rows(Words.t(s), face, width)
	var lines: Array[String] = []
	var line := ""
	for word in s.split(" ", false):
		var next := line + (" " if not line.is_empty() else "") + word
		if h.width(next, face) <= width:
			line = next
			continue
		if not line.is_empty():
			lines.append(line)
		line = ""
		if h.width(word, face) <= width:
			line = word
			continue
		for letter in word:
			if h.width(line + letter, face) > width and not line.is_empty():
				lines.append(line)
				line = ""
			line += letter
	if not line.is_empty():
		lines.append(line)
	return lines


func _effect(h, r: Rect2, text: String) -> void:
	var font := "body" if h.touch else "label"
	var gap := 14 if h.touch else 12
	var rows := maxi(1, floori(r.size.y / gap))
	var lines := _wrap(h, text, font, r.size.x)
	if lines.size() > rows and h.touch:
		font = "label"
		gap = 12
		rows = maxi(1, floori(r.size.y / gap))
		lines = _wrap(h, text, font, r.size.x)
	page_count = maxi(1, ceili(float(lines.size()) / rows))
	page = clampi(page, 0, page_count - 1)
	var first := page * rows
	var count := mini(rows, lines.size() - first)
	var y := r.position.y + floorf((r.size.y - count * gap) / 2.0)
	for j in count:
		h.txt(Vector2(r.position.x, y + gap * j), lines[first + j], font, INK)


func _reason(g, i: int, o: String) -> String:
	if _sold(g, i):
		return "Sold"
	if g.phase == "shop" and not g._market_allows(int(g.shop_items[i].price)):
		if g.gold - int(g.shop_items[i].price) >= g._next_low_bet():
			return Words.t("Shadow toll")
		return Words.t("Keep %d for Low") % g._next_low_bet()
	if o.begins_with("patron/"):
		return "Already seated" if g._owns_patron(o.substr(7)) else "Sell a Patron"
	return "Wagers full"


func _note(g, i: int, o: String) -> String:
	if o == "charm/false_trail" and not _can(g,i,o): return Words.t("Free a slot")
	if not _can(g, i, o):
		return _reason(g, i, o)
	if g.phase == "shop":
		var left: int = g.gold - int(g.shop_items[i].price)
		return Words.t("%d gold left") % left
	if g.phase == "sweep":
		return "Free pack"
	if o.begins_with("patron/"):
		return "Patron bar"
	if o.begins_with("spell/"):
		return "Choose a swap" if g._spells_used() >= g.max_spells else "Spell bar"
	if o.begins_with("charm/"):
		return "Use now" if g._held_used() >= g._charm_slots() else "Charm bar"
	return "Fairy gold"


func _details(g, r: Rect2, o: String, i: int, ready: bool) -> void:
	var h = g.host
	var cv: CanvasItem = h.canvas
	var sale: String = g._sale_label() if g.phase in ["shop", "pack"] else ""
	if not Frame.nine(cv, "small_frame", r):
		_plate(h, r, GOLD)
	if not sale.is_empty():
		var seat: int = g.sell_what.substr(5).to_int() if g.sell_what.begins_with("seat/") else -1
		o = ("patron/" + str(g.patrons[seat])) if seat >= 0 else g.sell_what
	if o == "" or (sale.is_empty() and not ready):
		var message := "Nothing left to offer." if o == "" else "Revealing the cards..."
		h.txt_c(r.get_center().x, r.get_center().y - 7, message, "body", h.MUTED)
		return
	var d: Array = g._describe(o)
	var text := str(d[2])
	var status := ""
	var right := 116 if h.touch else 104
	var divider := r.end.x - right
	var width := divider - r.position.x - 19
	if o.begins_with("patron/"):
		var index: int = g.sell_what.substr(5).to_int() if not sale.is_empty() else -1
		status = g._patron_status(o.substr(7), sale.is_empty(), index)
		var hint: String = g._offer_hint(o)
		if hint != "":
			status = hint + Words.t(" in deck")
	if g.phase == "shop" and sale.is_empty() and g._rental(g.shop_items[i]):
		text = Words.t("Rental for 2 dealers. ") + text
	var feeding := Feast.previewing(g)
	if feeding:
		var meal := Feast.neighbor(g)
		d[1] = g._patron_text("Eat %s?") % g._patron_text(g.PATRONS[meal][0])
		status = g._patron_text("Slots %d to %d") % [g.seats, g.seats - 1]
		text = g._patron_text(Feast.MEALS[meal])
		if g._rent_left("patron", "mimic") >= 0:
			text = g._patron_text("Rented chest. Slot loss lasts all run.") + " " + text
	var meta := status if not status.is_empty() else str(d[0])
	var name := str(d[1])
	var face := _fit(h, name, width * 0.53)
	var x := r.position.x + 10
	var name_w: float = h.width(name, face)
	h.txt(Vector2(x, r.position.y + 4), name, face, GOLD)
	var meta_face := _fit(h, meta, width - name_w - 14, "label")
	if h.width(meta, meta_face) > width - name_w - 14:
		text = meta + ". " + text
		meta = ""
	_star(cv, Vector2(x + name_w + 7, r.position.y + 13), 1, GOLD)
	h.txt(Vector2(x + name_w + 14, r.position.y + 6), meta, meta_face, WARN if feeding else (MINT if status != "" else h.MUTED))
	_effect(h, Rect2(x, r.position.y + 21, width, r.size.y - 26), text)
	cv.draw_rect(Rect2(divider, r.position.y + 6, 1, r.size.y - 12), Color("#594269"))
	var caption: String = {"shop":Words.t("Buy"), "pack":Words.t("Keep"), "reward":Words.t("Take"), "sweep":Words.t("Open")}[g.phase]
	var id := "market_accept"
	var note := ""
	var can := true
	var colour := MINT
	if feeding:
		id = "mimic_confirm"
		caption = g._patron_text("Devour")
		note = g._patron_text("Slot lost for run")
		colour = WARN
	elif not sale.is_empty():
		id = "sell"
		caption = Words.t("Sell  +") + sale.get_slice("+", 1)
		note = Words.t("Select to cancel")
		colour = LIGHT
	else:
		can = _can(g, i, o)
		note = _note(g, i, o)
		if not can:
			caption = Words.t("Sold") if _sold(g, i) else (Words.t("Unavailable") if page_count == 1 else note)
			if g.phase == "shop" and not _sold(g, i) and not g._market_allows(int(g.shop_items[i].price)):
				caption = Words.t("Locked") if page_count == 1 else note
		elif g.phase == "shop":
			caption = Words.t("Buy  %d") % int(g.shop_items[i].price)
		if h.touch and h.touch_armed == action and not action.is_empty():
			id = "touch_confirm"
			caption = Words.t("Confirm") if g.phase != "shop" else Words.t("Confirm  %d") % int(g.shop_items[i].price)
		if not can:
			colour = WARN
	var height := 36 if h.touch else 20
	var y := r.position.y + (6 if h.touch else 11)
	var button := Rect2(divider + 7, y, right - 15, height)
	Buttons.draw(h, g.clock, id, button, caption, true, can)
	if page_count > 1:
		var more := Rect2(button.position.x, button.end.y + 1, button.size.x, 20)
		Buttons.draw(h, g.clock, "market_page", more, Words.t("More  %d/%d") % [page + 1, page_count])
	else:
		h.txt_c(button.get_center().x, button.end.y + 3, note, _fit(h, note, button.size.x + 3, "label"), colour)


func _next(g) -> Array:
	var final_hunt: bool = g._hunt_table() and g.round_no + 1 >= g.HUNT_LEN
	var mid: bool = g._hunt_table() and g.HUNT_BOSSES.has(g.round_no + 1)
	var name := "Next dealer"
	var rule := "Empty her purse"
	var desc := ""
	if final_hunt:
		name = Words.t(g.FINAL_BOSSES[g.final_boss][0])
		rule = Words.t("Final boss")
		desc = Words.t(g.FINAL_BOSSES[g.final_boss][2])
	elif g.DEALERS.has(g.next_dealer):
		name = Words.t(g.DEALERS[g.next_dealer][0])
		rule = str(g.TRICK_SHORT.get(g.next_dealer, Words.t("Boss") if mid else Words.t("Win your name")))
		if "(" in rule:
			rule = rule.get_slice("(", 1).trim_suffix(")").capitalize() if Words.locale == "en" else Words.t(rule)
		desc = g._dealer_rule(g.next_dealer, g.house_broken)
		if g.house_broken and g.next_dealer == "thorn_queen":
			rule = Words.t("Face cards refill her purse")
	if g.next_dealer == "queen" or final_hunt:
		desc += Words.t(" Win a crown with fewer than 3 losses.")
	var button := "Face the Boss" if mid else "Next Dealer"
	if final_hunt:
		button = "Final Boss"
	elif g.next_dealer == "queen":
		button = "Face the Queen"
	return [name, rule, desc, button]


func next_panel_rect(g) -> Rect2:
	var p: Rect2 = g.side_at
	# The trash target stays beside the panel, even with four touch rows.
	var bottom := p.end.y - 7
	var y := maxf(g.charm_area.end.y + 3, bottom - 62)
	return Rect2(p.position.x + 6, y, p.size.x - 41, bottom - y)


# The shop's footer is occupied even when a tooltip is only one line.
func shop_tip_rect(g) -> Rect2:
	var p: Rect2 = g.side_at
	var bottom := next_panel_rect(g).position.y - 4
	var height: float = 12.0 * g.host.lines(p.size.x - 18, g.tip, "label") + 10
	if str(g.host.hover).begins_with("held/"):
		bottom = minf(bottom, g.held_y - 4)
	elif str(g.host.hover).begins_with("cast/"):
		# Extra shadow spells can place the focused row near the bottom.
		for hit in g.host.hits:
			if hit[0] == g.host.hover:
				var row: Rect2 = hit[1]
				if bottom - height < row.end.y + 4:
					bottom = row.position.y - 4
				break
	return Rect2(p.position.x + 3, bottom - height, p.size.x - 6, height)


func draw_shop_tip(g) -> void:
	var r := shop_tip_rect(g)
	_plate(g.host, r, Color("#9978c7"), 3)
	g.host.wrap(r.position + Vector2(6, 5), r.size.x - 12, g.tip, "label", INK, 12.0)


func _next_panel(g, next: Array) -> void:
	var h = g.host
	var r := next_panel_rect(g)
	var bottom := r.end.y
	if r.size.y < 27:
		return
	_plate(h, r, Color("#583d76"), 3)
	var sz := minf(26.0 if r.size.x >= 131 else 22.0, r.size.y - 6)
	var tile := Rect2(r.position.x + 3, roundf(r.get_center().y - sz / 2), sz, sz)
	if not str(g.next_dealer).is_empty():
		g._trick_tile(tile, g.next_dealer, next[0], next[2], GOLD)
	var col := Rect2(tile.end.x + 3, r.position.y, r.end.x - tile.end.x - 6, r.size.y)
	var mid := col.get_center()
	var top := r.size.y > 48
	if top:
		h.txt_c(r.get_center().x, r.position.y + 4, "NEXT DEALER", "micro", GOLD)
	var face := _fit(h, next[0], col.size.x, "body")
	var lines := _wrap(h, next[0], face, col.size.x)
	var start := r.position.y + (17 if top else 3)
	var gap := 13 if face == "body" else 11
	var summary := _wrap(h, next[1], "micro", col.size.x)
	var left: float = bottom - start - gap * lines.size()
	var show_rule := summary.size() * 10 <= left - 3
	if not show_rule:
		start += floorf((left - 3) * 0.5)
	for line in lines:
		h.txt_c(mid.x, start, line, face, INK)
		start += gap
	if show_rule:
		start += maxf(1, floorf((left - summary.size() * 10 - 3) * 0.5))
		for line in summary:
			h.txt_c(mid.x, start, line, "micro", h.MUTED)
			start += 10


func _footer(g, f: Rect2) -> void:
	var h = g.host
	var ht := 38 if h.touch else 20
	var cy := f.end.y - 30
	var y := cy - ht / 2.0
	var left := Rect2(f.position.x + 6, y, 80, ht)
	var right := Rect2(f.end.x - 99, y, 94, ht)
	if g.phase == "shop":
		var next := _next(g)
		_next_panel(g, next)
		var price: int = g._reroll_price()
		var word := Words.t("Reroll  free") if price == 0 else Words.t("Reroll  %d") % price
		if Feast.previewing(g):
			Buttons.draw(h, g.clock, "market_cancel", left, g._patron_text("Cancel"))
		elif Feast.selected(g):
			Buttons.draw(h, g.clock, "mimic_feed", left, g._patron_text("Feed"), true, Feast.ready(g))
		else:
			Buttons.draw(h, g.clock, "reroll", left, word, false, g._market_allows(price))
		Buttons.draw(h, g.clock, "leave_shop", right, next[3] if g._can_reach_bet() else Words.t("End run"))
	elif g._pack_revealing():
		Buttons.draw(h, g.clock, "pack_reveal", right, Words.t("Reveal"))
	elif g.phase != "sweep":
		Buttons.draw(h, g.clock, "skip", right, "Skip", false, g.phase != "pack" or g.clock >= g.pack_skip_after)
	if g.phase != "shop" and g.sell_what != "":
		Buttons.draw(h, g.clock, "market_cancel", left, "Cancel")
	var x := f.position.x + 109
	h.txt_c(x, cy - 13, "PATRONS", "micro", h.MUTED)
	h.txt_c(x, cy, "%d / %d" % [g._seats_used(), g.seats], "body", GOLD)


func _sync(g, list: Array) -> void:
	var h = g.host
	var key := "%s|%s|%s|%s|%s|%s" % [g.phase, g.round_no, g.rerolls, g.pack_at, g.offer_at, list]
	if key != _session:
		_session = key
		unpin()
		focus = -1
		page = 0
		started = -100.0
	if list.is_empty():
		focus = -1
		action = ""
		shown = ""
		return
	if focus < 0 or focus >= list.size() or _sold(g, focus):
		focus = 0
		for i in list.size():
			if not _sold(g, i):
				focus = i
				break
	if h.click_word() == "Select":
		pinned = false
	var over: String = h.drag_id if h.dragging else h.hover
	if h.touch and h.touch_armed != "":
		over = h.touch_armed
	var i := _index(g, over)
	if over != _over and i >= 0 and i < list.size() and _revealed(g, i) and not _sold(g, i):
		if (not pinned or h.dragging or h.touch) and g.sell_what == "":
			_select(g, i, true)
	_over = over
	action = "%s/%d" % [PREFIX[g.phase], focus]
	shown = str(list[focus])


func _reveal(g, f: Rect2, i: int, r: Rect2, o: String, selected: bool) -> bool:
	var progress := 1.0
	if g.phase == "pack":
		progress = (g.clock - g.pack_at - g.PACK_BURST - 0.13 * i) / 0.34
	elif g.phase == "reward":
		progress = (g.clock - g.offer_at - 0.05 - 0.13 * i) / 0.34
	if progress <= 0.0:
		return false
	if progress >= 1.0:
		g._saw(o)
		_card(g, r, i, o, selected)
		return true
	var cv: CanvasItem = g.host.canvas
	var k: float = 1.0 - pow(1.0 - progress, 3.0)
	var origin := Vector2(f.get_center().x, f.position.y + 116)
	var at := origin.lerp(r.get_center(), k)
	var sy := 0.55 + 0.45 * k
	var sx := maxf(0.05, absf(cos(progress * PI)))
	var size := Vector2(sx * sy, sy)
	if progress < 0.5:
		cv.draw_set_transform(at, (1.0 - k) * 0.4 * (1 if i % 2 == 0 else -1), size)
		g._draw_back(Rect2(-r.size * 0.5, r.size), g._kind_colour(o).lightened(0.3))
	else:
		cv.draw_set_transform(at - r.get_center() * size, 0.0, size)
		_card(g, r, i, o, selected)
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return false


func draw(g, felt: Rect2) -> void:
	var h = g.host
	var list := _offers(g)
	_sync(g, list)
	_forest(g, felt)
	_header(g, felt)
	var plate_h := 69 if h.touch else 62
	var plate := Rect2(felt.position.x + 10, felt.end.y - 65 - plate_h, felt.size.x - 20, plate_h)
	var n := maxi(1, list.size())
	var gap := 10 if n >= 5 else (14 if n == 4 else 22)
	var width := minf(110 if n < 4 else 104, floorf((felt.size.x - 28 - (n - 1) * gap) / n))
	var x0 := roundf(felt.get_center().x - 0.5 * (width * n + (n - 1) * gap))
	var price_h := 13 if g.phase == "shop" else 0
	var height := plate.position.y - (felt.position.y + 57) - price_h - 10
	if g.phase == "pack" and g.clock - g.pack_at < g.PACK_BURST + 0.8:
		g._draw_pack_burst(Vector2(felt.get_center().x, felt.position.y + 116), g.clock - g.pack_at)
	var pointer := -1.0
	for i in list.size():
		var o := str(list[i])
		var lit: bool = i == focus and g.sell_what == "" and not _sold(g, i)
		var r := Rect2(x0 + i * (width + gap), felt.position.y + 57, width, height)
		var hit := r.grow_individual(0, 6, 0, price_h)
		# Preserve the whole button, even when a portrait needs less width.
		if o.begins_with("patron/"):
			var art_h := height - 8 - (3 if g.phase == "shop" else 0)
			var card_w := minf(width, 8 + roundf(art_h * 5.0 / 7.0))
			r.position.x += roundf((width - card_w) * 0.5)
			r.size.x = card_w
		if lit:
			r.position.y -= 6
			pointer = r.get_center().x
		if _reveal(g, felt, i, r, o, lit) and not _sold(g, i):
			var id := "%s/%d" % [PREFIX[g.phase], i]
			# Even an unaffordable card can be inspected. Only the action spends gold.
			h.hits.append([id, hit, true])
			if h.touch_reading and h.hover == id:
				var desc: Array = g._describe(o)
				g.tip = "%s: %s" % [desc[1], desc[2]]
	var ready := focus >= 0 and _revealed(g, focus)
	if pointer > 0 and ready:
		var at := Vector2(pointer, plate.position.y - 1)
		h.canvas.draw_colored_polygon(PackedVector2Array([at - Vector2(7, 0), at - Vector2(0, 7), at + Vector2(7, 0)]), GOLD)
		h.canvas.draw_colored_polygon(PackedVector2Array([at - Vector2(5, 0), at - Vector2(0, 5), at + Vector2(5, 0)]), NIGHT)
	_details(g, plate, shown, focus, ready)
	_footer(g, felt)
