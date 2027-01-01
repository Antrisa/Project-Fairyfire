extends RefCounted
const Catalog = preload("res://scripts/achievement_catalog.gd")
const Words = preload("res://scripts/words.gd")
const PATH := "res://art/arcade/achievements/"
const PREFIX := "book/award/"
var selected := "GJ_FIRST_GOLD"
var _icons := {}

func subtitle(earned: Dictionary) -> String:
	var n := 0
	for id in Catalog.GOALS:
		if earned.has(id):
			n += 1
	return "%s    %d / %d" % [Words.t("Achievements"), n, Catalog.GOALS.size()]

func _icon(h, id: String, r: Rect2, earned: bool, detail := false) -> void:
	var cv: CanvasItem = h.canvas
	if id == Catalog.SECRET and not earned:
		cv.draw_colored_polygon(h.cut_rect(r, 5), h.RULE)
		cv.draw_colored_polygon(h.cut_rect(r.grow(-2), 4), Color("#140e25"))
		h.txt_c(r.get_center().x, r.get_center().y - 13, "?", "title", h.MUTED)
		return
	if not _icons.has(id):
		_icons[id] = load(PATH + id + ".png")
	cv.draw_texture_rect(_icons[id], r, false, Color.WHITE if earned or detail else Color("#8c83a7"))
	if earned and not detail:
		var edge := r.end - Vector2(4, 4)
		cv.draw_colored_polygon(h.cut_rect(Rect2(edge - Vector2(5,5), Vector2(11,11)), 2), Color("#10222b"))
		cv.draw_polyline(PackedVector2Array([edge + Vector2(-3,0), edge + Vector2(-1,2), edge + Vector2(4,-3)]), h.TEAL, 2.0)

func draw(h, felt: Rect2, earned: Dictionary) -> void:
	var cv: CanvasItem = h.canvas
	var ids := Catalog.GOALS.keys()
	var pointer: Vector2 = h.pointer()
	var start := (felt.position + Vector2((felt.size.x - 414) / 2.0, 73)).round()
	var rects: Array[Rect2] = []
	for i in ids.size():
		var id: String = ids[i]
		var hit := PREFIX + id
		var r := Rect2(start + Vector2((i % 10) * 42, (i / 10) * 43), Vector2(36, 36))
		rects.append(r)
		h.hits.append([hit, r.grow(2), false])
		if (h.pad.active and h.pad.focus == hit) or (not h.pad.active and r.grow(2).has_point(pointer)):
			selected = id
	for i in ids.size():
		var r := rects[i]
		if ids[i] == selected:
			cv.draw_colored_polygon(h.cut_rect(r.grow(3), 4), h.GOLD)
			cv.draw_colored_polygon(h.cut_rect(r.grow(1), 3), Color("#151024"))
		_icon(h, ids[i], r, earned.has(ids[i]))
	# Keep the selected goal readable while moving to another tab or Back.
	var plate := Rect2(start + Vector2(-5, 86), Vector2(424, 72))
	cv.draw_colored_polygon(h.cut_rect(plate, 5), h.RULE)
	cv.draw_colored_polygon(h.cut_rect(plate.grow(-1), 4), Color("#140e25"))
	var done := earned.has(selected)
	var secret := selected == Catalog.SECRET and not done
	var title: String = "Hidden achievement" if secret else Catalog.GOALS[selected][0]
	var goal: String = "Earn this achievement to reveal its secret." if secret else Catalog.GOALS[selected][1]
	var state := "Unlocked" if done else "Locked"
	_icon(h, selected, Rect2(plate.position + Vector2(5, 4), Vector2(64,64)), done, true)
	var pos := plate.position + Vector2(78, 5)
	h.txt(pos, title, "strong", h.GOLD)
	h.txt(Vector2(plate.end.x - 10 - h.width(state, "label"), pos.y + 2), state, "label", h.TEAL if done else h.MUTED)
	h.wrap(pos + Vector2(0, 19), 336.0, goal, "body", h.INK, 15.0)
