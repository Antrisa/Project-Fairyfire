extends RefCounted
## Observe cards that the table actually painted face up. A concealed card,
## a pack preview or a trip through the deck cannot spend the lesson.
const Words := preload("res://scripts/words.gd")
const Frames := preload("res://scripts/ui_frames.gd")
const TrickFaces := preload("res://scripts/trick_faces.gd")
const KEY := "cards_tip_name"
const DURATION := 8.0
const TABLE_PHASES := ["turn", "insure", "dealer", "result"]
var visible_card := false
var showing := false
var elapsed := 0.0


static func wild() -> String:
	return Words.t("Wild for either side. It picks the best value from 1 to 11.")


static func bonus() -> String:
	return Words.t("Win with it in hand for ×3 gold.")


func observe(g, c: Dictionary) -> void:
	if c.has("spent") or g.clock - float(g.born.get(c.id, -10.0)) < g.SLIDE:
		return
	if g.theirs.size() > 1 and g.theirs[1] == c and g.clock - g.flip_at < g.TURN_OVER:
		return
	visible_card = true


func tick(g, delta: float) -> void:
	if showing:
		# Count time only while the panel was actually rendered.
		elapsed += delta
		if elapsed >= 0.75 and not g.host.best.has(KEY):
			g.host.best[KEY] = 1
		showing = false
	if g.phase not in TABLE_PHASES:
		elapsed = 0.0


func ready(g) -> bool:
	if not visible_card or elapsed >= DURATION or (elapsed == 0 and g.host.best.has(KEY)):
		return false
	if g.preview_boot or g.deck_view or g.phase not in TABLE_PHASES:
		return false
	if not g.dice_wait.is_empty() or g.switch_pick or g.seat_focus != "":
		return false
	if g.host.dragging or g.host.touch_reading or g.host.touch_armed != "":
		return false
	if g.host.menu != null and g.host.menu.active():
		return false
	if g.said_t > 0 and not g.foresight.is_empty():
		return false
	return not (g.first_hand.active() or g._intro_alpha() > 0.0)


func draw(g, felt: Rect2) -> void:
	showing = ready(g)
	if not showing:
		return
	var h = g.host
	var width := minf(186.0, floorf(felt.size.x / 2.0) - 35.0)
	var body := wild()
	var reward := bonus()
	var room := width - 20.0
	var rows: int = h.lines(room, body, "label") + h.lines(room, reward, "label")
	# Leave the dealer's speech bubble and both hands uncovered.
	var x := felt.position.x + 7 if g.said_t > 0 else felt.end.x - width - 7
	var r := Rect2(x, felt.position.y + 39, width, 32 + rows * 13)
	if not Frames.nine(h.canvas, "small_frame", r):
		h.panel(r)
	var at := r.position + Vector2(10, 5)
	h.canvas.draw_texture_rect_region(TrickFaces.ATLAS,
		Rect2(at + Vector2(0, 4), Vector2(24, 10)), Rect2(93, 10, 24, 10))
	h.txt(at + Vector2(29, 0), "Your name", "strong", Color("#ffda78"))
	var y: float = h.wrap(at + Vector2(0, 18), room, body, "label", h.INK, 13)
	h.wrap(Vector2(at.x, y + 1), room, reward, "label", h.TEAL, 13)
