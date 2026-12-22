extends RefCounted
## Inventory order is important to The Fetch. Only page the view, never
## reorder the stored items or assign new indices to their input targets.
const SIDE := 30
const GAP := 4
var page := 0
var pages := 1


static func sockets(g) -> int:
	# A shadow is drawn, but never fills an ordinary socket. If a Patron
	# stops providing capacity, still show every item the player owns.
	return g.held.size() + maxi(0, g._charm_slots() - g._held_used())


static func columns(width: float) -> int:
	return maxi(1, floori((width + GAP) / (SIDE + GAP)))


func advance() -> void:
	page = (page + 1) % pages


func draw(g, origin: Vector2, width: float, max_side: int) -> Rect2:
	var count := sockets(g)
	var cols := columns(width)
	var rows := 2 if count > cols else 1
	var capacity := rows * cols
	var per_page := capacity - 1 if count > capacity else capacity
	pages = maxi(1, ceili(float(count) / per_page))
	page = clampi(page, 0, pages - 1)
	var edge := SIDE if rows > 1 else mini(max_side, floori((width + GAP) / maxi(1, count)) - GAP)
	var area := Rect2(origin, Vector2(width, rows * (edge + GAP) - GAP))
	var first := page * per_page
	for cell in mini(per_page, count - first):
		var offset := Vector2(cell % cols, floori(float(cell) / cols)) * (edge + GAP)
		g._held_box(first + cell, Rect2(origin + offset, Vector2.ONE * edge))
	if pages > 1:
		_draw_pager(g.host, Rect2(area.end - Vector2.ONE * edge, Vector2.ONE * edge))
	return area


func _draw_pager(h, r: Rect2) -> void:
	var cv: CanvasItem = h.canvas
	var hot: bool = h.hover == "charm_page"
	var ink: Color = Color("#ffe294") if hot else Color("#ece1ff")
	h.hits.append(["charm_page", r, true])
	cv.draw_colored_polygon(h.cut_rect(r, 3), ink if hot else Color("#997ac8"))
	cv.draw_colored_polygon(h.cut_rect(r.grow(-1), 2), Color("#583e85") if hot else Color("#342453"))
	var mid := r.get_center()
	var p := mid + Vector2(0, -6)
	for x in [-4, 2]:
		cv.draw_polyline(PackedVector2Array([p + Vector2(x,-4), p + Vector2(x+4,0), p + Vector2(x,4)]), ink, 1.7)
	var label := "%d/%d" % [page+1, pages]
	h.txt_c(mid.x, mid.y, label, "micro", ink)


static func empty(h, r: Rect2) -> void:
	var c := r.get_center().floor()
	h.canvas.draw_rect(Rect2(c - Vector2(3, 0), Vector2(7, 1)), h.EDGE)
	h.canvas.draw_rect(Rect2(c - Vector2(0, 3), Vector2(1, 7)), h.EDGE)


# Violet shading and a rippling edge identify copies without obscuring the icon.
const EDGE := 30
const FRAMES := 24
const RAMP := [
	Color("#0b061d"), Color("#220e3c"), Color("#3a175b"), Color("#582388"),
	Color("#7531ba"), Color("#a158df"), Color("#c888ff"), Color("#dfbeff"), Color("#fbebff")
]
static var _tints := {}
static var _veil: Texture2D


static func paint(g, r: Rect2, index: int, inset: int, usable := true) -> void:
	var cv: CanvasItem = g.host.canvas
	var item: Dictionary = g.held[index]
	var id := str(item.id)
	var negative := bool(item.dark)
	var icon: Texture2D = g.market._texture(g, "charm_icons/" + id)
	if icon != null:
		cv.draw_texture_rect(_moonlight(icon) if negative else icon, r.grow(-inset), false)
	else:
		g._charm_art(id, r.grow(-2))
	if not usable:
		cv.draw_rect(r.grow(-1), Color(0.04, 0.03, 0.09, 0.45))
	if negative:
		_shadow(cv, r, g.clock, index, usable)


static func _moonlight(source: Texture2D) -> Texture2D:
	# Map the tiny icon only on first use. Leave the originals, the shop and
	# the save untouched. Keep the core in colour, especially the four dyes.
	var key := source.get_instance_id()
	if _tints.has(key):
		return _tints[key]
	var im := source.get_image()
	if im == null or im.is_empty() or (im.is_compressed() and im.decompress() != OK):
		_tints[key] = source
		return source
	var middle := Vector2(im.get_size()) * 0.5
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			var d := Vector2(x, y).distance_to(middle)
			var level := clampi(floori((c.r * 0.24 + c.g * 0.55 + c.b * 0.21) * 9.0), 0, 8)
			var edge := smoothstep(6.5, 13.0, d)
			var ink: Color = RAMP[maxi(0, level - 1) if level < 7 else level]
			ink = ink.lerp(c, 0.58 - 0.54 * edge)
			ink.g *= 0.89
			ink.a = c.a
			im.set_pixel(x, y, ink)
	var texture := ImageTexture.create_from_image(im)
	_tints[key] = texture
	return texture


static func _rim() -> Image:
	var rim := Image.create(EDGE, EDGE, false, Image.FORMAT_RGBA8)
	for y in EDGE:
		for x in EDGE:
			var dx := mini(x, EDGE - 1 - x)
			var dy := mini(y, EDGE - 1 - y)
			var d := mini(dx, dy)
			var corner := dx + dy
			if corner < 3:
				continue
			var col := Color.TRANSPARENT
			if d == 0 or corner == 3:
				col = Color("#8355c1") if corner > 6 else Color("#d7a2ff")
			elif d == 1 or corner == 4:
				col = Color("#351758")
			elif d == 2:
				col = Color("#130626ce")
			rim.set_pixel(x, y, col)
	return rim


static func _sheet() -> Texture2D:
	# A three-second loop in whole pixels. One sheet serves every slot and
	# every scale, without per-frame image generation or gameplay RNG.
	var sheet := Image.create(EDGE * FRAMES, EDGE, false, Image.FORMAT_RGBA8)
	var rim := _rim()
	for n in FRAMES:
		var start := n * EDGE
		sheet.blit_rect(rim, Rect2i(0, 0, EDGE, EDGE), Vector2i(start, 0))
		var phase := n * TAU / FRAMES
		for i in range(5, 26):
			var wave := sin(phase + 0.47 * i)
			var y := 27 + roundi(wave)
			sheet.fill_rect(Rect2i(start + i, y, 1, 28 - y), Color("#1d083b"))
			sheet.set_pixel(start + i, y - 1, Color("#27105a9c"))
			sheet.set_pixel(start + i, y, Color("#ca7cff") if wave < -0.6 else Color("#7a31c3"))
		for i in range(15, 26):
			var sweep := sin(phase + 0.56 * i)
			var x := 27 + roundi(sweep)
			sheet.fill_rect(Rect2i(start + x, i, 28 - x, 1), Color("#1d083b"))
			sheet.set_pixel(start + x - 1, i, Color("#27105a9c"))
			sheet.set_pixel(start + x, i, Color("#ca7cff") if sweep < -0.6 else Color("#7a31c3"))
		var star := Vector2i(start + 26, 26)
		for ray in [Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT]:
			sheet.set_pixelv(star + ray * 2, Color("#652aaf"))
			sheet.set_pixelv(star + ray, Color("#da92ff") if n < 7 else Color("#a969ed"))
		sheet.set_pixelv(star, Color("#fff4ff"))
	return ImageTexture.create_from_image(sheet)


static func _shadow(cv: CanvasItem, r: Rect2, clock: float, index: int, usable: bool) -> void:
	if _veil == null:
		_veil = _sheet()
	var tick := posmod(floori(clock * 8) + index * 5, FRAMES)
	var src := Rect2(tick * EDGE, 0, EDGE, EDGE)
	cv.draw_texture_rect_region(_veil, r, src, Color(1, 1, 1, 1.0 if usable else 0.78))
