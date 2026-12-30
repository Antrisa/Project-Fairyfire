extends RefCounted
const Words := preload("res://scripts/words.gd")
# The record is read-only. Painting and paging must not touch the game RNG.
const Buttons := preload("res://art/arcade/controls/table_buttons.gd")
const Frames := preload("res://scripts/ui_frames.gd")
const PER_PAGE := 14
const LINES := {
	"selkie": "You watched the card. I watched the tide.",
	"lamplighter": "I kept a light on for you. You never came home.",
	"sorrel": "Keep the lesson, love. I'll keep the gold.",
	"thorn_queen": "You reached for the rose again.",
	"winter_king": "Even gold goes cold in my hands.",
	"glamourer": "You watched the wrong hand.",
	"puck": "Did you see where I put your luck?",
	"moth_queen": "Just one more turn around the flame.",
	"piper": "That last note cost you dearly.",
	"spider": "You tugged the very thread I hoped for.",
	"coin_hag": "Hear that? Your last coin singing.",
	"changeling": "Would you know your luck if I gave it back?",
	"brollachan": "Who told you the dark was empty?",
	"mirror_maid": "I saw you stand before you did.",
	"huntress": "The hounds knew your step.",
	"spinner": "And there goes the last of your thread.",
	"bean_nighe": "I washed your name out at the ford.",
	"glaistig": "The grass remembers where you fell.",
	"cailleach": "Spring can wait another hand.",
	"morrigan": "My crows called it on the first deal.",
	"erl_queen": "The gate was so close, wasn't it?",
	"moth_empress": "Even your shadow flew toward the light.",
	"queen": "I'll keep your name beside my crown.",
	"shadow_queen": "I liked you better without a name.",
}

var page := 0
var _portrait_key := ""
var _portrait: Texture2D


func _pages(g) -> int:
	return maxi(1, ceili(g.beaten.size() / float(PER_PAGE)))


func press(g, id: String) -> bool:
	if g.phase not in ["won", "over"]:
		return false
	if id == "record_all":
		page = 0
		g.record_all = not g.record_all and not g.beaten.is_empty()
		return true
	if not g.record_all:
		return false
	if id == "record_prev":
		page = maxi(0, page - 1)
	elif id == "record_next":
		page = mini(page + 1, _pages(g) - 1)
	return true


func _defeat_name(g) -> String:
	if g.boss == "final":
		return Words.t(g.FINAL_BOSSES[g.final_boss][0])
	if g.dealer == "queen":
		return Words.t("Aurelith, the Shadow Queen") if g._shadow() else Words.t("Queen Aurelith")
	return Words.t(g.DEALERS[g.dealer][0])


func _cause(g) -> String:
	if g.over_why == g.RIDE_FELL or g.over_why == g.GATE_SHUT:
		return Words.t(g.over_why)
	if g.over_why != "":
		return Words.t("Deal %d  /  Needed %d gold for Low") % [g.game_no, g._bets()[0]]
	return Words.t("Deal %d  /  Out of gold") % g.game_no


func defeat(g, f: Rect2, tone: Color, t: float) -> void:
	var h = g.host
	var cv: CanvasItem = h.canvas
	var r := Rect2(f.position + Vector2(8, 207), Vector2(217, 85))
	Frames.nine(cv, "small_frame", r)
	var key: String = "shadow_queen" if g.dealer == "queen" and g._shadow() else str(g.dealer)
	var art: String = "queen" if key == "shadow_queen" else key
	if _portrait_key != art:
		_portrait_key = art
		_portrait = g._texture("res://art/arcade/dealers/%s/portrait.png" % art)
	var pr := Rect2(r.position + Vector2(10, 10), Vector2(52, 52))
	cv.draw_rect(pr, Color("#181224"))
	if _portrait != null:
		var cell: Vector2 = g._portrait_cell(art, "talking", maxf(t - 0.45, 0.0))
		cv.draw_texture_rect_region(_portrait, pr, Rect2(cell * 128, Vector2(128, 128)))
	Frames.nine(cv, "portrait_frame", pr.grow(4))
	var x := r.position.x + 70
	var width := r.end.x - x - 7
	var name := _defeat_name(g)
	var caption := Words.t("DEFEATED BY")
	if g.house_broken:
		caption = Words.t("FREE PLAY %d  /  DEFEATED BY") % g.fp_depth
	elif g.boss == "final":
		caption = Words.t("DEFEATED BY  /  FINAL BOSS")
	h.txt(Vector2(x, r.position.y + 4), caption, "micro", tone)
	h.txt(Vector2(x, r.position.y + 15), name, "strong" if h.width(name, "strong") <= width else "label", h.IVORY)
	var quote := "\"%s\"" % Words.t(LINES.get(key, "The house keeps the last word."))
	var face := "body" if h.lines(width, quote, "body") <= 2 else "label"
	h.wrap(Vector2(x, r.position.y + 32), width, quote, face, Color("#efe1ff"), 14 if face == "body" else 11)
	var cause := _cause(g)
	h.txt_c(r.get_center().x, r.end.y - 17, cause, "label" if h.width(cause, "label") <= r.size.x - 12 else "micro", tone)


func summary(g, r: Rect2, tone: Color) -> void:
	var h = g.host
	var y := r.end.y - 44
	var count: int = maxi(0, g.beaten.size() - g.legacy_clears)
	h.txt_c(r.position.x + 57, y + 2, Words.t("Dealers defeated"), "label", tone)
	h.txt_c(r.position.x + 57, y + 15, str(count), "strong", h.IVORY)
	var height := 36 if h.touch else 20
	Buttons.draw(h, g.clock, "record_all", Rect2(r.end.x - 94, y + (0 if h.touch else 8), 82, height), Words.t("See more"), false, not g.beaten.is_empty())


func draw(g, felt: Rect2, tone: Color) -> void:
	var h = g.host
	var cv: CanvasItem = h.canvas
	h.hits.clear()
	g.tip = ""
	cv.draw_rect(felt, Color(0.03, 0.02, 0.07, 0.91))
	var r := felt.grow(-12)
	g._af_frame(r, tone, true)
	var pages := _pages(g)
	page = clampi(page, 0, pages - 1)
	var n: int = g.beaten.size()
	var defeated: int = maxi(0, n - g.legacy_clears)
	h.txt_c(r.get_center().x, r.position.y + 9, Words.t("DEALERS DEFEATED   %d") % defeated, "strong", tone)
	var sub := Words.t("Listed in play order")
	if g.legacy_clears > 0:
		sub = Words.t("Earlier saves list clears without recording the purse.")
	elif g.rounds_done > n:
		sub = Words.t("%d more outlasted with gold left") % (g.rounds_done - n)
	h.txt_c(r.get_center().x, r.position.y + 27, sub, "label", h.MUTED)
	var first := page * PER_PAGE
	var visible := mini(PER_PAGE, n - first)
	var cols := 1 if visible <= PER_PAGE / 2 else 2
	var rows := maxi(1, ceili(float(visible) / cols))
	var y0 := 48 + 10 * (PER_PAGE / 2 - rows)
	var col_w := floorf((r.size.x - 24) / cols)
	for i in visible:
		var index := first + i
		var at := r.position + Vector2(12 + col_w * (i / rows), y0 + 27 * (i % rows))
		var box := Rect2(at, Vector2(col_w - 2, 24))
		cv.draw_colored_polygon(h.cut_rect(box, 3), Color("#302641") if (i % rows) % 2 == 0 else Color("#251c37"))
		var old: bool = index < g.legacy_clears
		h.txt(at + Vector2(6, 5), str(index + 1), "label", tone)
		var label: String = str(g.beaten[index])
		var width := col_w - (77 if old else 33)
		var face := "body" if h.width(label, "body") <= width else "label"
		if h.width(label, face) > width:
			face = "micro"
		if h.width(label, face) > width:
			h.wrap(at + Vector2(24, 1), width, label, face, h.IVORY, 10)
		else:
			h.txt(at + Vector2(24, 5), label, face, h.IVORY)
		if old:
			h.txt(Vector2(box.end.x - 44, at.y + 6), Words.t("CLEARED"), "micro", h.MUTED)
	var tall := 36 if h.touch else 20
	var y := r.end.y - tall - 12
	var center := r.get_center().x
	Buttons.draw(h, g.clock, "record_all", Rect2(center - 50, y, 100, tall), Words.t("Back"), true)
	if pages > 1:
		Buttons.draw(h, g.clock, "record_prev", Rect2(r.position.x + 14, y, 90, tall), Words.t("Previous"), false, page > 0)
		Buttons.draw(h, g.clock, "record_next", Rect2(r.end.x - 104, y, 90, tall), Words.t("Next"), false, page + 1 < pages)
		h.txt_c(center + 76, y + tall * 0.5 - 7, "%d / %d" % [page + 1, pages], "label", h.MUTED)

