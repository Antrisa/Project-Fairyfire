extends RefCounted
## The pictures live on a 30 × 42 grid. Values stay live, including rolls,
## signed picks and the localized labels in the footer.
const ATLAS := preload("res://art/arcade/card_parts/trick_faces.png")
const Words := preload("res://scripts/words.gd")
const Effects := preload("res://scripts/card_effects.gd")
const Burn := preload("res://scripts/ember_burn.gd")
const SIZE := Vector2(30, 42)
enum { DIE, EVEN, ODD, NAME }
const LABELS := ["DIE", "EVEN", "ODD", "NAME"]
const INKS := [Color("#edb6ff"), Color("#7cffe2"), Color("#ffb57c"), Color("#ffdc7e")]
const ICE := Color("#acf4ff")
# Solid 3 × 3 pips at 2×. Keep the three on a straight diagonal, and tilt
# the two columns of the busier faces with the edges of the upper die.
const PIP_SIZE := 1.5
const PIPS := [[], [3], [0, 6], [0, 3, 6], [0, 1, 5, 7], [0, 1, 3, 5, 7], [0, 1, 2, 4, 5, 7]]
const POINTS := [Vector2(4.5, 2.5), Vector2(8.5, 3), Vector2(4, 4.5), Vector2(6.5, 4.5),
	Vector2(8.5, 5), Vector2(3.5, 6.5), Vector2(8.5, 6.5), Vector2(8.5, 7)]


static func kind(c: Dictionary) -> int:
	if c.star:
		return NAME if c.get("name", false) else -1
	if c.get("die", false):
		return DIE
	if c.has("opts"):
		return EVEN if int(c.opts[0]) == 2 else ODD
	return -1


static func value(c: Dictionary, which: int) -> String:
	if which == NAME:
		return "×3"
	if c.has("pick"):
		return str(int(c.pick))
	if which == DIE:
		return "%d  %d" % [c.d1, c.d2] if c.has("d1") else "?"
	return "%d %d %d" % c.opts


static func pip_origin(side: int, i: int) -> Vector2:
	var point: Vector2 = POINTS[i]
	if side == 0:
		return Vector2(16 - point.x - PIP_SIZE, 17 + point.y)
	return Vector2(14, 10) + point


static func _pips(cv: CanvasItem, at: Vector2, c: Dictionary) -> void:
	var ink := Color("#101e47") if c.neg else Color("#311439")
	for side in 2:
		# Undealt cards carry an illustrative pair and a question mark.
		var roll := int(c.get("d1", 4) if side == 0 else c.get("d2", 5))
		for i in PIPS[roll]:
			# Both faces are above the final playable Ember edge.
			cv.draw_rect(Rect2(at + pip_origin(side, i), Vector2.ONE * PIP_SIZE), ink)


static func draw(h, c: Dictionary, at: Vector2, step: int, which: int) -> void:
	var neg := bool(c.neg) and which != NAME
	var src := Vector2(which, 1 if neg else 0) * SIZE
	if step > 0:
		Burn.paper(h.canvas, ATLAS, at, src, step)
		if c.has("spent"):
			return
	else:
		h.canvas.draw_texture_rect_region(ATLAS, Rect2(at, SIZE), Rect2(src, SIZE))
	if which == DIE:
		_pips(h.canvas, at, c)
	var ink: Color = ICE if neg else INKS[which]
	var frost := step > 0 and bool(c.get("frozen", false))
	var room := 16 if frost else 24
	var text := ("-" if neg else "") + value(c, which)
	var legacy: bool = "mobile_type" in h and h.mobile_type == null
	var face := "micro" if legacy else "rank"
	var y := 0.6
	if not legacy and h.width(text, face) > room:
		face = "card_tag" if h.width(text, "card_tag") <= room else "card_small"
		y = 1.5
	h.txt_c(at.x + (10 if frost else 15), at.y + y, text, face, ink if neg or which == NAME else Color("#fff5dc"))
	# Finishes occupy the footer. Keep the value readable on all Ember stages.
	if step > 0 or c.get("frozen", false) or c.get("rainbow", false) or Effects.finish(c) != "":
		return
	var label := Words.t(LABELS[which])
	var font := "micro" if legacy else "card_tag"
	if not legacy and h.width(label, font) > 24:
		font = "card_small"
	h.txt_c(at.x + 15, at.y + (30 if legacy else 32), label, font, ink)
