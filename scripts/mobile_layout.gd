extends RefCounted
# Android uses physical window coordinates at the root. One transform on the host
# fits everything (including the opening and menu) inside the current safe area.
const BASE := Vector2(640, 360)
const MAX_VIEW := Vector2(840, 480)
const SKY := preload("res://art/arcade/title/sky.png")
const FRAME := preload("res://art/arcade/enchant/frame.png")


static func fit(window: Vector2, safe: Rect2) -> Dictionary:
	var screen := Rect2(Vector2.ZERO, window.max(Vector2.ONE))
	var usable := screen.intersection(safe)
	if not usable.has_area():
		usable = screen
	var factor := minf(usable.size.x / BASE.x, usable.size.y / BASE.y)
	var logical := (usable.size / factor + Vector2(0.0001, 0.0001)).floor().clamp(BASE, MAX_VIEW)
	var origin := (usable.get_center() - logical * factor * 0.5).round()
	var layer := Transform2D(0, Vector2.ONE * factor, 0, origin)
	return {"size": logical, "transform": layer, "backdrop": layer.affine_inverse() * screen}


# Keep the corners, gold trim and divider at their native widths. Insert space
# only in the plain strips. The middle seam moves with the shop's wider stalls.
static func frame(cv: CanvasItem, size: Vector2, extra_left: float) -> void:
	if size == BASE:
		cv.draw_texture(FRAME, Vector2.ZERO)
		return
	var dx := size.x - BASE.x
	var dy := size.y - BASE.y
	var sx := [0, 400, 408, 570, 578, 640]
	var tx := [0, 400, 408 + extra_left, 570 + extra_left, 578 + dx, size.x]
	var sy := [0, 130, 140, 360]
	var ty := [0, 130, 140 + dy, size.y]
	for i in sx.size() - 1:
		for j in sy.size() - 1:
			var source := Rect2(sx[i], sy[j], sx[i+1] - sx[i], sy[j+1] - sy[j])
			var dest := Rect2(tx[i], ty[j], tx[i+1] - tx[i], ty[j+1] - ty[j])
			cv.draw_texture_rect_region(FRAME, dest, source)


static func shop_extra(phase: String, width: float) -> float:
	if phase in ["shop", "reward", "pack", "swap", "pickspell", "sweep"]:
		return floorf(maxf(0, width - BASE.x) * 0.6)
	return 0.0
