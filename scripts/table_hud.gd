extends RefCounted
## Layout for the felt and its sidebar. All rectangles are in game coordinates.
const Side := preload("res://art/arcade/enchant/sidebar.png")
const Words := preload("res://scripts/words.gd")
const FILL := Color("#19152b")
const MINT := Color("#8ce3c6")
const IVORY := Color("#fff2cb")
const GOLD := Color("#f5c96c")
const INK := Color("#eee7ff")


static func word(value: String) -> String:
	return Words.t(value)


static func plate(h, r: Rect2, rim: Color, base: Color, radius: float = 3) -> void:
	var cv: CanvasItem = h.canvas
	cv.draw_colored_polygon(h.cut_rect(r, radius), rim)
	cv.draw_colored_polygon(h.cut_rect(r.grow(-1), radius - 1), base)


static func center(h, box: Rect2, label: String, face: String, colour: Color) -> void:
	var cv: CanvasItem = h.canvas
	var width: float = h.width(label, face)
	var factor := minf(1.0, box.size.x / maxf(1.0, width))
	var offset := 10 if face == "strong" else (9 if face == "body" else (8 if face == "label" else 7))
	var pt := (box.get_center() - Vector2(width * factor * 0.5, offset)).round()
	cv.draw_set_transform(pt, 0.0, Vector2(factor, 1))
	h.txt(Vector2.ZERO, label, face, colour)
	cv.draw_set_transform(Vector2.ZERO)


static func menu(h) -> void:
	var cv: CanvasItem = h.canvas
	var r := Rect2(13, 4, 70, 17)
	h.hits.append(["touch_pause", Rect2(8, 1, 84, 24), true])
	var hot: bool = h.hover == "touch_pause" or (
		h.touch_id == "touch_pause" and h._hit_at(h.pointer()) == "touch_pause")
	plate(h, r, GOLD if hot else Color("#a98dd9"), Color("#673b98") if hot else Color("#3e2c5e"), 4)
	cv.draw_rect(Rect2(r.position + Vector2(4, 1), Vector2(r.size.x - 8, 1)), Color("#704d92"))
	cv.draw_rect(Rect2(r.position + Vector2(4, 15), Vector2(r.size.x - 8, 1)), Color("#261a43"))
	var caption := word("MENU")
	var font := "body" if Words.locale in ["zh", "ko"] else "strong"
	var size := minf(48.0, h.width(caption, font))
	var left := floorf(r.get_center().x - (size + 14) * 0.5)
	for i in [0, 5]:
		cv.draw_rect(Rect2(left + i, 9, 3, 9), Color("#2e1536"))
		cv.draw_rect(Rect2(left + i, 8, 3, 9), GOLD)
		cv.draw_rect(Rect2(left + i, 8, 3, 1), IVORY)
	center(h, Rect2(left + 14, r.position.y, size, r.size.y), caption, font, INK)


# Slice around the two stat counters, the dividing rules and the gold corners.
# Moving the rules with the rows keeps the original ornaments off live controls.
static func background(h, p: Rect2, divider: float) -> void:
	var cv: CanvasItem = h.canvas
	var ys := [0, 38, 63, 70, 188, 196, 285, 315, 323]
	var dy := [0, 38, 54, 61, divider - 4, divider + 4, p.size.y - 43, p.size.y - 8, p.size.y]
	var xs := [0, 10, 70, 80, 140, 150]
	var half := floorf(p.size.x / 2)
	var dx := [0, 10, half - 5, half + 5, p.size.x - 10, p.size.x]
	for row in ys.size() - 1:
		for col in xs.size() - 1:
			var src := Rect2(xs[col], ys[row], xs[col + 1] - xs[col], ys[row + 1] - ys[row])
			var box := Rect2(p.position + Vector2(dx[col], dy[row]), Vector2(dx[col + 1] - dx[col], dy[row + 1] - dy[row]))
			cv.draw_texture_rect_region(Side, box, src)


static func modifiers(g, p: Rect2, counts: Array, shoe_visible: bool) -> void:
	var h = g.host
	var cv: CanvasItem = h.canvas
	var area := Rect2(p.position + Vector2(9, 38), Vector2(p.size.x - 18, 17))
	if not shoe_visible and not g.deck_view and g.phase not in ["over", "won", "book", "decks", "title"]:
		var hot: bool = h.hover == "deckview" and not g.deck_view
		h.hits.append(["deckview", area.grow(2), true])
		plate(h, area, MINT if hot else Color("#997dca"), Color("#533e7e") if hot else Color("#382751"))
		var text := word("View deck")
		var w := minf(area.size.x - 26, h.width(text,"label"))
		var start := roundf(area.get_center().x - (w + 17) / 2)
		var origin := Vector2(start, area.position.y + 3)
		for i in 2:
			var card := Rect2(origin + Vector2(i * 3, i * 2), Vector2(7, 9))
			cv.draw_rect(card, IVORY)
			cv.draw_rect(card.grow(-1), Color("#754796"))
		cv.draw_rect(Rect2(origin + Vector2(6, 5), Vector2(1, 3)), GOLD)
		cv.draw_rect(Rect2(origin + Vector2(5, 6), Vector2(3, 1)), GOLD)
		center(h, Rect2(start + 17, area.position.y, w, area.size.y), text,"label", IVORY)
		if hot: g.tip = word("See your whole deck.")
		return
	var labels := [word("SHADOW"), word("TRICK"), word("GILT")]
	var hues := [Color("#d4aff9"), Color("#99d9ff"), GOLD]
	var face := "body" if p.size.x >= 196 else "label"
	var total := 0.0
	for font in [face,"label","micro"]:
		face = font
		total = 0.0
		for k in 3:
			total += h.width(labels[k] + " " + str(counts[k]), face)
		if total <= area.size.x - 14: break
	var gap := clampf(floorf((area.size.x - total) / 2), 5, 16)
	var factor := minf(1.0, (area.size.x - gap * 2) / maxf(1.0, total))
	var x := floorf(area.get_center().x - (total * factor + gap * 2) / 2)
	for k in 3:
		var l: String = labels[k] + " " + str(counts[k])
		var w: float = h.width(l, face) * factor
		center(h, Rect2(x, area.position.y, w, area.size.y), l, face, hues[k])
		x += w + gap


static func shoe(g, pos: Vector2, left: String, colour: Color) -> Rect2:
	var h = g.host
	var face := "label"
	var view := word("View deck")
	var view_w := clampf(ceilf(h.width(view,"label")) + 10, 44, 55)
	var left_w := clampf(ceilf(h.width(left, face)) + 9, 41, 104 - view_w)
	var w := left_w + view_w
	var ticket := Rect2(minf(pos.x + 45 - w, roundf(pos.x - w * 0.5)), pos.y + 21, w, 16)
	var focus: bool = h.hover == "deckview" and not g.deck_view
	var sub := Rect2(ticket.end.x - view_w, ticket.position.y, view_w, 16)
	plate(h, ticket, Color("#8068a2"), Color("#110e20"))
	plate(h, sub, IVORY if focus else GOLD, Color("#8250b0") if focus else Color("#482e70"))
	center(h, Rect2(ticket.position, Vector2(left_w, 16)).grow(-2), left, face, colour)
	center(h, sub.grow(-3), view,"label", IVORY)
	# Use the silhouette of the shoe and the whole label as one control.
	var hit := Rect2(ticket.position.x, pos.y - 21, w, 58)
	h.hits.append(["deckview", hit, true])
	return hit


static func charm_size(g, count: int, width: float) -> Vector2:
	var high := mini(46, floori(g.side_at.end.y - 47 - g.held_y - 14))
	var wide := floori((width - 4 * maxi(count - 1, 0)) / maxi(count, 1))
	# The Market illustrations are 118 x 58. Keep both edges when space permits.
	var full := roundi((high - 4) * 118.0 / 58.0) + 4
	wide = clampi(wide, 30, full)
	return Vector2(wide, mini(high, wide + 4))


static func charm(g, t: Rect2, id: String) -> void:
	var cv: CanvasItem = g.host.canvas
	# The wide illustration contains the whole scene. The small icon is hand
	# composed for narrow sockets, where a crop could cut off the item.
	var inner := t.grow(-2)
	if inner.size.x > inner.size.y * 1.11:
		var art = g.market._texture(g,"tiles/charm_" + id)
		if art != null:
			var span := minf(118, roundf(58 * inner.size.x / inner.size.y))
			cv.draw_texture_rect_region(art, inner, Rect2(floorf((118 - span) * 0.5), 0, span, 58))
			return
	var texture = g.market._texture(g,"charm_icons/" + id)
	var sz := minf(inner.size.x, inner.size.y)
	var icon := Rect2((inner.get_center() - Vector2.ONE * sz * 0.5).round(), Vector2.ONE * sz)
	if texture != null: cv.draw_texture_rect(texture, icon, false)
	else: g._charm_art(id, icon)


static func trash_rect(p: Rect2) -> Rect2:
	return Rect2(p.end - Vector2(47, 44), Vector2(37, 35))


# Test against the painted plate, including the clipped corners. A near miss
# or a hidden bin must never throw anything away.
static func over_bin(r: Rect2, point: Vector2) -> bool:
	if not r.has_point(point):
		return false
	var inset := r.size * 0.5 - (point - r.get_center()).abs()
	return inset.x + inset.y >= 5.0


static func record_rect(p: Rect2) -> Rect2:
	return Rect2(p.position.x + 10, p.end.y - 44, p.size.x - 62, 35)


static func footer(g, p: Rect2) -> void:
	var h = g.host
	var r := record_rect(p)
	var area := r.grow(-5)
	var held: bool = h.dragging and not g.market.is_card(g, h.drag_id)
	if held or g.show_bin_hint():
		var near: bool = held and over_bin(trash_rect(p), h.pointer())
		var action := word("Release to discard") if near else word("Drag to discard")
		plate(h, r, Color("#ff826e") if near else Color("#bd8695"),
				Color("#501c35") if near else FILL, 4)
		var face := "body" if h.width(action, "body") <= area.size.x else "label"
		center(h, Rect2(area.position + Vector2(0, -2), Vector2(area.size.x, 15)), action, face, IVORY)
		center(h, Rect2(area.position + Vector2(0, 13), Vector2(area.size.x, 13)), word("No gold back"), "micro", GOLD)
		return
	var score := int(h.best.get("cards", 0))
	var text := word("BEST  %d DEALERS") % score
	plate(h, r, Color("#584074"), FILL, 4)
	var use_cup := r.size.x >= 116
	var face := "body" if r.size.x > 130 else "label"
	if use_cup:
		var w := minf(area.size.x - 21, h.width(text, face))
		var at := Vector2(roundf(r.get_center().x - (21 + w) * 0.5), floorf(r.get_center().y) - 7)
		trophy(h.canvas, at)
		area = Rect2(at.x + 21, area.position.y, w, area.size.y)
	if h.width(text, face) > area.size.x * 1.09:
		face = "micro"
	center(h, area, text, face, MINT)


static func trophy(cv: CanvasItem, at: Vector2) -> void:
	var dark := Color("#aa562d")
	cv.draw_rect(Rect2(at + Vector2(0, 2), Vector2(15, 5)), GOLD, false, 1)
	cv.draw_rect(Rect2(at + Vector2(2, 7), Vector2(11, 1)), dark)
	cv.draw_rect(Rect2(at + Vector2(6, 8), Vector2(3, 5)), dark)
	cv.draw_rect(Rect2(at + Vector2(7, 8), Vector2(1, 5)), GOLD)
	cv.draw_rect(Rect2(at + Vector2(4, 12), Vector2(7, 2)), GOLD)
	cv.draw_rect(Rect2(at + Vector2(3, 14), Vector2(9, 1)), dark)
	for i in 4:
		cv.draw_rect(Rect2(at + Vector2(3 + i, i + 1), Vector2(9 - 2 * i, 5)), GOLD)
		cv.draw_rect(Rect2(at + Vector2(10 - i, 3 + i * 2), Vector2(1, 2)), dark)
	cv.draw_rect(Rect2(at + Vector2(2, 1), Vector2(11, 1)), IVORY)
	cv.draw_rect(Rect2(at + Vector2(4, 2), Vector2(1, 3)), IVORY)


static func bin_icon(h, r: Rect2, active: bool, over: bool) -> void:
	var cv: CanvasItem = h.canvas
	var rim := Color("#ffa489") if active else Color("#c696b4")
	var light := Color("#fff0df") if not over else Color("#fffbd0")
	var mid := Color("#ffab8c") if active else Color("#f1b2a0")
	var ink := Color("#632542") if over else Color("#43203b")
	plate(h, r, light if over else rim, Color("#ad3451") if over else (Color("#632644") if active else Color("#40203d")), 5)
	cv.draw_rect(Rect2(r.position + Vector2(5, 1), Vector2(r.size.x - 10, 1)), Color("#ffffff30"))
	var pos := (r.get_center() - Vector2(10, 11)).floor()
	var lid := -3 if over else (-1 if active else 0)
	cv.draw_rect(Rect2(pos + Vector2(2, 8), Vector2(17, 13)), ink)
	cv.draw_rect(Rect2(pos + Vector2(3, 8), Vector2(15, 12)), light)
	cv.draw_rect(Rect2(pos + Vector2(4, 20), Vector2(13, 1)), mid)
	cv.draw_rect(Rect2(pos + Vector2(16, 8), Vector2(2, 12)), mid)
	for k in 3:
		cv.draw_rect(Rect2(pos + Vector2(5 + 4 * k, 10), Vector2(2, 8)), ink)
	cv.draw_rect(Rect2(pos + Vector2(1, 5 + lid), Vector2(19, 2)), mid)
	cv.draw_rect(Rect2(pos + Vector2(1, 4 + lid), Vector2(19, 2)), light)
	cv.draw_rect(Rect2(pos + Vector2(7, 1 + lid), Vector2(7, 2)), light)
	for i in [7, 12]: cv.draw_rect(Rect2(pos + Vector2(i, 3 + lid), Vector2(2, 1)), light)
