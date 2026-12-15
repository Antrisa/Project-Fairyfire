extends RefCounted
const Words := preload("res://scripts/words.gd")
# Phone Grimoire. The table holds the grid, and the sidebar keeps the last
# tapped entry open. A held finger can preview other icons without changing it.
const Buttons := preload("res://art/arcade/controls/table_buttons.gd")
const Lock := preload("res://art/arcade/ui/deck_select/lock.png")
const COLUMNS := 6
const PER_PAGE := COLUMNS * 3
const CELL := Vector2(64, 54)
const STEP := Vector2(72, 60)


static func draw(g, felt: Rect2, panel: Rect2) -> void:
	var h = g.host
	var cv: CanvasItem = h.canvas
	g._dim(felt, "THE GRIMOIRE", Words.t("%d OF %d FOUND") % [g._book_found(), g._book_total()])
	var counts := []
	for i in g.BOOK_TABS.size():
		var group := str(g.BOOK_TABS[i][1])
		var found := 0
		for id in g._book_ids(group):
			if g._seen(group + "/" + id):
				found += 1
		counts.append(found)
		var cap := Words.t(str(g.BOOK_TABS[i][0]).capitalize())
		if group != "stats":
			cap += " %d" % found
		Buttons.draw(h, g.clock, "book_tab/%d" % i, Rect2(felt.position + Vector2(14 + i * 72, 46), Vector2(68, 32)), cap, i == g.book_tab)
	var footer := felt.end.y - 50
	Buttons.draw(h, g.clock, "book_close", Rect2(felt.get_center().x - 56, footer, 112, 40), "Back", true)
	g._af_frame(panel, h.GOLD, true)
	var kind := str(g.BOOK_TABS[g.book_tab][1])
	if kind == "stats":
		g._draw_stats(felt)
		_progress(g, panel, counts)
		return
	var ids: Array = g._book_ids(kind)
	var pages := maxi(1, ceili(float(ids.size()) / PER_PAGE))
	g.book_page = clampi(g.book_page, 0, pages - 1)
	if pages > 1:
		Buttons.draw(h, g.clock, "book_leaf/-1", Rect2(felt.position.x + 14, footer, 60, 40), "<", false, g.book_page > 0)
		Buttons.draw(h, g.clock, "book_leaf/1", Rect2(felt.end.x - 74, footer, 60, 40), ">", false, g.book_page < pages - 1)
		h.txt_c(felt.end.x - 118, footer + 10, "%d / %d" % [g.book_page + 1, pages], "strong", h.IVORY)
	var entries := PackedStringArray()
	var first := ""
	for id in ids.slice(g.book_page * PER_PAGE, (g.book_page + 1) * PER_PAGE):
		var key := kind + "/" + str(id)
		entries.append(key)
		if first == "" and g._seen(key):
			first = key
	var focus: String = g.book_focus
	if h.touch_reading and h.hover.begins_with("book_entry/"):
		focus = h.hover.trim_prefix("book_entry/")
	if not entries.has(focus):
		focus = first if first != "" else entries[0]
	var origin := felt.position + Vector2(16, 86)
	for i in entries.size():
		var key := entries[i]
		var r := Rect2(origin + Vector2(i % COLUMNS, i / COLUMNS) * STEP, CELL)
		var seen: bool = g._seen(key)
		var selected := key == focus
		var border: Color = h.GOLD if selected else (h.EDGE if seen else Color("#38304c"))
		cv.draw_rect(r.grow(2 if selected else 1), border)
		_icon(g, key, r, seen)
		h.hits.append(["book_entry/" + key, r, true])
	_details(g, panel, focus, int(counts[g.book_tab]), ids.size())


static func _icon(g, key: String, r: Rect2, seen: bool) -> void:
	var h = g.host
	var cv: CanvasItem = h.canvas
	if not seen:
		cv.draw_rect(r, Color("#151024"))
		if g._unlocked(key):
			h.txt_c(r.get_center().x, r.get_center().y - 12, "?", "headline", Color("#807099"))
		else:
			cv.draw_texture_rect(Lock, Rect2(r.get_center() - Vector2(12, 12), Vector2(24, 24)), false)
	elif key.begins_with("dealer/"):
		if not g.tile_art.has(key):
			g.tile_art[key] = g._texture("res://art/arcade/dealers/%s/power_tile.png" % key.get_slice("/", 1))
		cv.draw_rect(r, Color("#17122a"))
		if g.tile_art[key] != null:
			var size := Vector2.ONE * minf(r.size.x, r.size.y)
			cv.draw_texture_rect(g.tile_art[key], Rect2(r.get_center() - size * 0.5, size), false)
	else:
		# At 64 x 54 the patron renderer uses the full 60 x 52 portrait.
		g._tile_art(key, r)


static func _description(g, key: String) -> Array:
	if not g._seen(key):
		if not g._unlocked(key):
			return ["Locked", str(g.UNLOCKS[key])]
		return ["Not yet found", "Discover this entry during a run to reveal its details."]
	if key.begins_with("dealer/"):
		var dealer: Array = g.DEALERS[key.get_slice("/", 1)]
		return [str(dealer[0]), str(dealer[1]) if dealer[1] != "" else "Your first dealer. Kind to newcomers."]
	var entry: Array = g._describe(key)
	return [str(entry[1]), str(entry[2])]


static func _details(g, p: Rect2, key: String, found: int, total: int) -> void:
	var h = g.host
	var cv: CanvasItem = h.canvas
	var text := _description(g, key)
	var w := p.size.x - 26
	var cx := p.get_center().x
	var heading := "%s   %d / %d" % [Words.t(g.BOOK_TABS[g.book_tab][0]), found, total]
	h.txt_c(cx, p.position.y + 8, heading, "body" if h.width(heading, "body") <= w else "label", h.TEAL)
	cv.draw_rect(Rect2(p.position.x + 12, p.position.y + 31, w + 2, 1), h.RULE)
	# Size the illustration to the space left by the text. Narrow screens
	# can spend more of this panel on long rules without moving the grid.
	var title := "headline" if h.width(text[0], "headline") <= w else "strong"
	var title_h: int = h.lines(w, text[0], title) * (26 if title == "headline" else 18)
	var face := "read"
	var gap := 18
	var room: float = p.size.y - 82 - title_h
	if h.lines(w, text[1], face) * gap > room - 54:
		face = "body"
		gap = 15
	var art_h: float = minf(108, room - h.lines(w, text[1], face) * gap)
	var y := p.position.y + 41
	if art_h >= 36:
		var zoom := minf(art_h / 58.0, w / 118.0)
		var size := Vector2(118, 58) * zoom
		var art := Rect2(Vector2(cx - size.x / 2, y).round(), size)
		cv.draw_rect(art.grow(1), h.EDGE)
		cv.draw_set_transform(art.position, 0, Vector2.ONE * zoom)
		_icon(g, key, Rect2(0, 0, 118, 58), g._seen(key))
		cv.draw_set_transform(Vector2.ZERO)
		y += size.y + 7
	var x := p.position.x + 13
	y = h.wrap(Vector2(x, y), w, text[0], title, h.GOLD, 26 if title == "headline" else 18)
	h.wrap(Vector2(x, y + 3), w, text[1], face, h.INK, gap)
	h.txt_c(cx, p.end.y - 27, "Tap an icon to read", "body", h.MUTED)


static func _progress(g, p: Rect2, counts: Array) -> void:
	var h = g.host
	h.txt_c(p.get_center().x, p.position.y + 15, "Collection", "headline", h.GOLD)
	for i in g.BOOK_TABS.size() - 1:
		var group := str(g.BOOK_TABS[i][1])
		var total: int = g._book_ids(group).size()
		var words := "%d / %d" % [counts[i], total]
		var x := p.position.x + 15
		var y: float = p.position.y + 56 + i * 47
		var w := p.size.x - 30
		h.txt(Vector2(x, y), str(g.BOOK_TABS[i][0]).capitalize(), "body", h.IVORY)
		h.txt(Vector2(x + w - h.width(words, "body"), y), words, "body", h.TEAL)
		h.canvas.draw_rect(Rect2(x, y + 21, w, 4), h.RULE)
		h.canvas.draw_rect(Rect2(x, y + 21, w * counts[i] / total, 4), h.TEAL)
