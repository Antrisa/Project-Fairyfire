extends RefCounted
# A split is still one deal. Only the Hit action operates these two table rules.
# Save files restart at the bet, before either dealer has offered a card or lost a light.
const LAMP := preload("res://art/arcade/waymarks/lamplighter.png")
const DARK := preload("res://art/arcade/waymarks/unlit.png")
const TIDE := preload("res://art/arcade/waymarks/selkie.png")
const SEA := Color("#84efde")
const BRASS := Color("#ffce70")
var tide_id := -1
var hits := 0
var off_at := [-10.0, -10.0]


func reset() -> void:
	tide_id = -1
	hits = 0
	off_at.fill(-10.0)


# The card stays on the house shoe. Standing never forces an extra dealer draw.
# Nudge can still pick its promised low card if the dealer stops naturally.
func offer(g) -> void:
	if g.dealer == "selkie" and g.phase == "turn" and not g.house.is_empty():
		tide_id = int(g.house.back().id)


func available(g) -> bool:
	# Nudge can take a low card from below an offered high card. Once
	# she has drawn, that high card is back on top but the offer is over.
	if g.phase == "dealer" and g.theirs.size() > 2:
		return false
	return g.dealer == "selkie" and tide_id >= 0 and not g.house.is_empty() and int(g.house.back().id) == tide_id


func lights(dealer: String) -> int:
	return maxi(0, 2 - hits) if dealer == "lamplighter" else 0


# Return true only when a shared card replaced a normal draw. Peek and Fortune
# still refer to the player's own shoe, which has not moved in that case.
func hit(g) -> bool:
	if available(g):
		g._take(g.house.pop_back())
		g.host.sfx("gt_card", 1.08, -4.0)
		g.host.sfx("gt_flip", 1.16, -8.0)
		return true
	if lights(g.dealer) > 0:
		hits += 1
		off_at[hits - 1] = g.clock
		g.host.sfx("gt_op_gem_off", 1.1 if hits == 1 else 0.86, -4.0)
	return false


static func symbol(id: String) -> Texture2D:
	match id:
		"selkie": return TIDE
		"lamplighter": return LAMP
		"unlit": return DARK
	return null


# The open space between the house chip rack and the dealer's first card.
static func card_center(felt: Rect2) -> Vector2:
	return felt.position + Vector2(148, 154)


func draw(g, felt: Rect2, switching: bool, mine_label: String, hers_label: String) -> void:
	if g.phase not in ["turn", "dealer"] or not available(g):
		return
	if switching and not g.glam_extra.is_empty():
		return
	var cv: CanvasItem = g.host.canvas
	var at := card_center(felt)
	var mine: bool = g.phase == "turn" and (not g.doubled or not g.split_wait.is_empty())
	var tint := SEA if mine else BRASS
	var frame := Rect2(at - Vector2(23, 45), Vector2(46, 72))
	cv.draw_colored_polygon(g.host.cut_rect(frame, 4), tint.darkened(0.3))
	cv.draw_colored_polygon(g.host.cut_rect(frame.grow(-1), 4), Color("#111126"))
	g.host.txt_c(at.x, frame.position.y + 1, mine_label if mine else hers_label, "label", tint)
	g._draw_play_card(g.house.back(), at - Vector2(17, 24) if g.host.touch else at - Vector2(15, 21), true)
	if frame.has_point(g.host.pointer()):
		g.tip = g._dealer_rule("selkie", g.house_broken)
	g.host.hits.append(["look/tide", frame, false])


# The scene has two hanging lanterns. Tint their actual glass, then let
# smoke rise from each cap. Background art stretches to fit the whole felt.
func canal(g, felt: Rect2, backdrop: Texture2D) -> void:
	var cv: CanvasItem = g.host.canvas
	var scale := felt.size / Vector2(466,319)
	for i in 2:
		var center := Vector2(60 if i == 0 else 406, 65)
		var p := (felt.position + center * scale).round()
		if i >= hits:
			var glow := 0.05 + 0.02 * sin(float(g.clock) * 6.0 + 3 * i)
			for j in 3:
				cv.draw_circle(p, (16 + j * 6) * scale.x, Color(BRASS, glow))
			continue
		var t: float = g.clock - off_at[i]
		var strength := smoothstep(0.0, 0.12, t)
		# Each layer reuses the original texture, so the frame stays registered
		# and its copperwork remains visible after the flame goes out.
		for j in 4:
			var size: Vector2 = [Vector2(42,46), Vector2(34,38), Vector2(26,34), Vector2(22,24)][j]
			var region := Rect2(center - size * 0.5, size)
			var target := Rect2(felt.position + region.position * scale, size * scale)
			var cool: Color = [Color(0.90,0.91,0.98), Color(0.79,0.79,0.92), Color(0.56,0.54,0.77), Color(0.15,0.16,0.38)][j]
			cv.draw_texture_rect_region(backdrop, target, region, Color(cool, strength))
		if t >= 0.0 and t < 0.72:
			for j in 6:
				var age := clampf((t - j * 0.047) / 0.47, 0.0, 1.0)
				var mist := p + Vector2(roundf((2+4*age)*sin(7*age+i)), roundf(-13 - 23*age))
				cv.draw_rect(Rect2(mist, Vector2(2,2)), Color(0.90,0.87,1.0,0.95 * sin(PI*age)))
