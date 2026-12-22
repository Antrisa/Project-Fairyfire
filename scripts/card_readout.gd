extends RefCounted
## Shared by the phone and desktop tables. Everything here is display-only.

const MINT := Color("#78ffe0")
const NIGHT := Color("#141027")
const STROKE := Color("#143340")


static func showing_switch(g) -> bool:
	if not (g.switch_pick or g.host.hover == "cast/swap" or g.host.touch_armed == "cast/swap"):
		return false
	# A mouse or controller may still be on the spell as the cards trade
	# places. Let that cast resolve before showing a possible reverse trade.
	if g.cast_id == "swap" and g.cast_t > 0.0 and not g.switch_pick and g.host.touch_armed != "cast/swap":
		return false
	return not g.host.dragging and not g.deck_view and g.dice_wait.is_empty() \
		and not g.theirs.is_empty() and g.spells.has("swap") and g._can_cast("swap")


static func projected(g, incoming: Dictionary, concealed: bool) -> String:
	# Never inspect a concealed card. Copy only the container and use the same
	# ace, wild, mirror, frost and Patron rules as the live hand.
	if concealed:
		return "?"
	var trial: Array = g.mine.duplicate()
	trial[-1] = incoming
	return str(g.total(trial, g._limit(trial)))


static func outline(g, card: Rect2, bright: bool = true) -> void:
	var cv: CanvasItem = g.host.canvas
	var edge: PackedVector2Array = g._closed(g.host.cut_rect(card.grow(0.8), 4))
	cv.draw_polyline(edge, STROKE, 2.6)
	cv.draw_polyline(edge, MINT if bright else Color("#63abae"), 1.5 if bright else 1.0)


## A compact change of total in the message lane, or next to the exact
## visible part of each of the Glamourer's cards. No new input regions.
static func result(g, pos: Vector2, before: String, after: String, warning: String, beside := false, bright := true) -> void:
	var h = g.host
	var cv: CanvasItem = h.canvas
	var over: bool = after != "?" and int(after) > g._limit()
	var ink: Color = Color("#ff9f9b") if over else MINT
	var edge: Color = MINT if bright else Color("#63abae")
	var shown := after + ("  " + (warning if not warning.is_empty() else "!") if over else "")
	var compact: bool = h.touch and not beside
	var face := "body"
	var w1: float = h.width(before, face)
	var w2: float = h.width(shown, face)
	var w := ceilf(w1 + w2) + 34
	var box := Rect2(roundf(pos.x - (w if beside else w * 0.5)), roundf(pos.y) - (6 if compact else 8), w, 13 if compact else 16)
	cv.draw_colored_polygon(h.cut_rect(box, 4), edge)
	cv.draw_colored_polygon(h.cut_rect(box.grow(-1), 3), NIGHT)
	var y: float = box.position.y - (2.5 if compact else (1.0 if h.touch else 0.0))
	h.txt(Vector2(box.position.x + 8, y), before, face, Color("#fff1ce"))
	h.txt(Vector2(box.end.x - w2 - 8, y), shown, face, ink)
	# Draw the arrow at table resolution so it works with every font fallback.
	var tip := Vector2(box.end.x - w2 - 12, box.get_center().y)
	cv.draw_rect(Rect2(tip - Vector2(10, 1), Vector2(7, 2)), edge)
	cv.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-5,-4), tip + Vector2(-5,4)]), edge)


## Double-ended indices. The atlas stays intact underneath, including
## the original portrait, and the gilt and enchantment passes follow.
const INKS := [Color("#184a31"), Color("#833e0c"), Color("#8b2a2d"), Color("#1f4177")]
const COURTS := [
	["011111", "000110", "000110", "000110", "000110", "110110", "110110", "011100"],
	["011110", "110011", "110011", "110011", "110011", "111011", "011110", "000011"],
	["110011", "110011", "110110", "111100", "111100", "110110", "110011", "110011"],
]
const SEASONS := [
	["00011", "01111", "11111", "11110", "10000"],
	["10101", "01110", "11111", "01110", "10101"],
	["00100", "10101", "11111", "01110", "00100"],
	["00100", "01110", "11111", "01110", "00100"],
]
static var indices := {}


static func _letters(im: Image, x: int, y: int, rows: Array, ink: Color) -> void:
	for row in rows.size():
		for col in rows[row].length():
			if rows[row][col] == "1":
				im.set_pixel(x + col, y + row, ink)


static func _index(rank: int, suit: int, neg: bool) -> Texture2D:
	# Cache just 24 tiny transparent overlays rather than painting every
	# pixel every frame when the player's entire deck is open.
	var id := (rank - 11) + 3 * suit + (12 if neg else 0)
	if indices.has(id):
		return indices[id]
	var im := Image.create(30, 42, false, Image.FORMAT_RGBA8)
	var paper := Color("#1c1633") if neg else Color("#fff5dc")
	var ink: Color = INKS[suit].lightened(0.70) if neg else INKS[suit]
	var w := 13 if neg else 10
	for y in 18:
		for x in w:
			var corner := mini(x + y, w-1-x + 17-y)
			if corner < 2:
				continue
			var rim := corner == 2 or x == 0 or x == w-1 or y == 0 or y == 17
			im.set_pixel(x, y, ink if rim else paper)
	_letters(im, w-8, 2, COURTS[rank-11], ink)
	_letters(im, 3 if neg else 2, 11, SEASONS[suit], ink)
	if neg:
		im.fill_rect(Rect2i(1,5,3,2), Color("#ffada7"))
	var other := im.duplicate() as Image
	other.flip_x()
	other.flip_y()
	im.blit_rect(other, Rect2i(30-w,24,w,18), Vector2i(30-w,24))
	indices[id] = ImageTexture.create_from_image(im)
	return indices[id]


static func corners(cv: CanvasItem, at: Vector2, c: Dictionary) -> void:
	cv.draw_texture(_index(c.rank, c.suit, c.neg), at)
