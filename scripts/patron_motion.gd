extends RefCounted
## Patrons are drawn from one lossless 1568 x 90 sheet per character. Each
## gesture starts and ends with the same still. Two 64 x 90 inlays follow
## the poses and stay fixed while the illustration moves.

const FRAMES := 24
const SPAN := 0.92
const CACHE_SIZE := 16
const FOLDER := "res://art/arcade/patrons/motion/"
const SEAT := 1
const OFFER := 2
const DETAIL := 3

static var sheets := {}
static var last_drawn := {}
static var checked := {}
static var last_frame := -1


static func supports(id: String) -> bool:
	if not checked.has(id):
		checked[id] = ResourceLoader.exists(FOLDER + id + ".png")
	return checked[id]


static func get_strip(id: String) -> Texture2D:
	if not supports(id):
		return null
	var now := Engine.get_process_frames()
	if now != last_frame:
		last_frame = now
		# Keep all sheets referenced by the current and previous canvas
		# commands alive, including a whole page in the Grimoire.
		if sheets.size() > CACHE_SIZE:
			for old in sheets.keys():
				if sheets.size() <= CACHE_SIZE:
					break
				if last_drawn[old] < now - 1:
					sheets.erase(old)
					last_drawn.erase(old)
	if not sheets.has(id):
		var tex := load(FOLDER + id + ".png") as Texture2D
		if tex == null or tex.get_size() != Vector2(60 * FRAMES + 128, 90):
			checked[id] = false
			push_warning("Using the still image for " + id)
			return null
		sheets[id] = tex
	last_drawn[id] = now
	return sheets[id]


static func pose_index(progress: float) -> int:
	if progress <= 0.0 or progress >= 1.0:
		return 0
	return clampi(int(progress * FRAMES), 0, FRAMES - 1)


static func draw(cv: CanvasItem, id: String, pic: Rect2, accent: Color, progress: float, kind: int) -> bool:
	var strip := get_strip(id)
	if strip == null:
		return false
	var index := pose_index(progress)
	cv.draw_rect(pic, Color("#100c20"))
	cv.draw_texture_rect_region(strip, pic, Rect2(60 * index, 0, 60, 84))
	_inlay(cv, pic, strip, kind, accent.r > accent.b and accent.g > 0.62)
	return true


static func _inlay(cv: CanvasItem, pic: Rect2, tex: Texture2D, kind: int, lit: bool) -> void:
	var margin := 2.0 if kind == OFFER else 1.0
	var bottom := 1.0 if kind == DETAIL else 2.0
	var ox := 60 * FRAMES + (64 if lit else 0)
	var left := pic.position.x
	var top := pic.position.y
	var width := pic.size.x
	var height := pic.size.y
	cv.draw_texture_rect_region(tex, pic, Rect2(ox + 2, 2, 60, 84))
	cv.draw_texture_rect_region(tex, Rect2(left, top - margin, width, margin), Rect2(ox + 2, 0, 60, 2))
	cv.draw_texture_rect_region(tex, Rect2(left, pic.end.y, width, bottom), Rect2(ox + 2, 86, 60, 4))
	cv.draw_texture_rect_region(tex, Rect2(left - margin, top, margin, height), Rect2(ox, 2, 2, 84))
	cv.draw_texture_rect_region(tex, Rect2(pic.end.x, top, margin, height), Rect2(ox + 62, 2, 2, 84))
