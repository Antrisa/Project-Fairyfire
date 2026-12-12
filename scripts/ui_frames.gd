extends RefCounted
# Z's UI windows pack (12 Dec, art/arcade/ui): stretchable 3 x 3 frames, cut into corners, edges and middle and
# stretched to any size, so one sheet dresses every window. Textures are loaded once and kept (a texture loaded
# while drawing draws white).

const DIR := "res://art/arcade/ui/"
static var _tex := {}


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load(DIR + name + ".png") if ResourceLoader.exists(DIR + name + ".png") else null
	return _tex[name]


# A 3 x 3 sheet (each cell c pixels) stretched over r. Returns false if the sheet is missing.
static func nine(cv: CanvasItem, name: String, r: Rect2, tint: Color = Color.WHITE) -> bool:
	var t := tex(name)
	if t == null:
		return false
	var c: float = t.get_width() / 3.0
	r = Rect2(r.position.round(), r.size.round())
	var xs := [r.position.x, r.position.x + c, r.end.x - c, r.end.x]
	var ys := [r.position.y, r.position.y + c, r.end.y - c, r.end.y]
	for j in 3:
		for i in 3:
			var dst := Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])
			if dst.size.x > 0 and dst.size.y > 0:
				cv.draw_texture_rect_region(t, dst, Rect2(i * c, j * c, c, c), tint)
	return true


# A three-part strip (left cap, middle, right cap) across w at p: the window header (caps 16) or the rule (caps 8).
static func strip(cv: CanvasItem, name: String, p: Vector2, w: float, cap: float) -> bool:
	var t := tex(name)
	if t == null:
		return false
	var h: float = t.get_height()
	var mid: float = t.get_width() - 2 * cap
	p = p.round()
	w = roundf(maxf(w, 2 * cap))
	cv.draw_texture_rect_region(t, Rect2(p, Vector2(cap, h)), Rect2(0, 0, cap, h))
	cv.draw_texture_rect_region(t, Rect2(p.x + cap, p.y, w - 2 * cap, h), Rect2(cap, 0, mid, h))
	cv.draw_texture_rect_region(t, Rect2(p.x + w - cap, p.y, cap, h), Rect2(t.get_width() - cap, 0, cap, h))
	return true


# One cell of a row of same-size cells (the slider pips, the checkbox).
static func cell(cv: CanvasItem, name: String, r: Rect2, k: int) -> bool:
	var t := tex(name)
	if t == null:
		return false
	var w: float = t.get_height() if name == "checkbox" else t.get_width() / 3.0
	cv.draw_texture_rect_region(t, Rect2(r.position.round(), r.size), Rect2(k * w, 0, w, t.get_height()))
	return true
