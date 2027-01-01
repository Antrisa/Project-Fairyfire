extends RefCounted
const Words := preload("res://scripts/words.gd")
## Glimmerjack • deck selection at 640 x 360. Game state and input stay in arcade_cards.gd.
const Buttons := preload("res://art/arcade/controls/table_buttons.gd")
const Frames := preload("res://scripts/ui_frames.gd")
const Backdrop := preload("res://art/arcade/ui/deck_select/sky.png")
const Vistas := preload("res://art/arcade/ui/deck_select/vistas.png")
const Rims := preload("res://art/arcade/ui/deck_select/rims.png")
const Lock := preload("res://art/arcade/ui/deck_select/lock.png")
const Details := preload("res://art/arcade/ui/deck_select/details.png")
const Badges := preload("res://art/arcade/ui/deck_select/badges.png")
const LAMPS := [Vector2(55, 10), Vector2(132, 3)]
const DROPS := [Vector2(14, 27), Vector2(30, 12), Vector2(95, 18)]
const GOLD := Color("#ffda72")
const WHITE := Color("#fff9ed")
const COOL := Color("#d6d0f0")
const THEMES := ["fair", "unseelie", "seelie", "bones", "hunt", "hollow", "moon", "changeling"]
const TINTS := ["#d8adff", "#f0a0ff", "#ffda87", "#b8ed80", "#ffa777", "#91fce4", "#a9ddff", "#e5ea8e"]
const RULES := {
	"fair": "52 cards, including a shadow 5, a gilded 9,\na die card and an Even Steven.",
	"unseelie": "Autumn and Winter cards from 2 to 6 are shadow cards. Start with the Magpie.",
	"seelie": "No 2s or 3s. All court cards are gilded.\nStart with 8 gold.",
	"bones": "Spring and Summer 2s to 6s are die cards.\nStart with Redraw.",
	"hunt": "All four Aces are wild.\nDealers start with 50% more gold.",
	"hollow": "40 cards, with no 2s, 3s or 4s.\nGain an extra charm slot.",
	"moon": "Eight Aces and no face cards.\nStart with the Moon Hare.",
	"changeling": "After the first dealer, four cards change rank at each new table.",
}
const OATH_TEXT := [
	"Survive five hands at each of ten tables, then face the Queen.",
	"Bankrupt each dealer. Losses refill her purse.\nBosses at 3 and 6. Final boss at 8.",
	"Dealers start with 25% more gold.",
	"Patrons and spells cost less and expire after two dealers.",
	"Lose one charm slot and one spell slot.\nGain two patron seats.",
	"Lost hands cost 25% more gold.",
	"Bosses start with 50% more gold.",
]


static func _shine(cv: CanvasItem, at: Vector2, col: Color, t: float) -> void:
	if t >= 0.6:
		return
	var r := 1 if t < 0.15 or t > 0.42 else 2
	cv.draw_rect(Rect2(at - Vector2(r, 0), Vector2(2*r+1, 1)), col)
	cv.draw_rect(Rect2(at - Vector2(0, r), Vector2(1, 2*r+1)), col)
	cv.draw_rect(Rect2(at, Vector2.ONE), WHITE)


# Keep the sky gradient, original lanterns and title rule at native scale.
# The open sky in the middle of the backdrop fills both outer ends.
static func _canopy(cv: CanvasItem, at: Vector2, span: float) -> void:
	for side in 2:
		var edge := at + Vector2((span - 1) * side, 0)
		var dir := 1 - 2 * side
		var corner := at + Vector2((span - 147) * side, 0)
		cv.draw_texture_rect_region(Backdrop, Rect2(corner, Vector2(147, 43)), Rect2(310, 0, 1, 43))
		# Each lamp includes the start of the rule on its own side.
		for lamp: Vector2 in LAMPS:
			var pin := edge + Vector2(dir * lamp.x, lamp.y)
			var x := lamp.x if side == 0 else Backdrop.get_width() - 1 - lamp.x
			cv.draw_rect(Rect2(pin.x, at.y, 1, lamp.y), Color("#a07255"))
			cv.draw_texture_rect_region(Backdrop, Rect2(pin.x - 3, pin.y, 7, 4), Rect2(x - 3, lamp.y, 7, 4))
			cv.draw_texture_rect_region(Backdrop, Rect2(pin.x - 15, pin.y + 4, 31, 29), Rect2(x - 15, lamp.y + 4, 31, 29))
		for drop: Vector2 in DROPS:
			var p := edge + Vector2(drop.x * dir, drop.y)
			var gem := GOLD if drop.x == 30 else Color("#cda0ff")
			cv.draw_rect(Rect2(p.x, at.y, 1, drop.y - 3), Color("#62466b"))
			cv.draw_rect(Rect2(p.x - 1, p.y - 6, 3, 1), Color("#bd9065"))
			cv.draw_rect(Rect2(p.x - 1, p.y - 2, 3, 5), gem.darkened(0.25))
			cv.draw_rect(Rect2(p.x - 2, p.y - 1, 5, 3), gem)
			cv.draw_rect(Rect2(p.x, p.y - 3, 1, 7), gem)
			cv.draw_rect(Rect2(p.x, p.y - 1, 1, 3), WHITE)
		_shine(cv, edge + Vector2(72 * dir, 8), Color("#b698df"), 0.0)
		_shine(cv, edge + Vector2(113 * dir, 32), Color("#ae85dc"), 0.0)


static func _tile(g, at: Vector2, i: int, id: String, wins: int) -> void:
	var h = g.host
	var cv: CanvasItem = h.canvas
	var r := Rect2(at, Vector2(72, 132))
	var action := "deck/%d" % i
	var active: bool = g._deck_open(id)
	var over: bool = h.hover == action
	var picked: bool = g.deck_sel == id
	var theme := maxi(0, THEMES.find(id))
	var tint := Color(TINTS[theme])
	h.hits.append([action, r, true])
	cv.draw_texture_rect_region(Vistas, r, Rect2(theme * 72, 0, 72, 132),
			Color.WHITE if active else Color(0.72, 0.72, 0.82))
	if picked or over:
		cv.draw_texture_rect_region(Rims, r, Rect2(0 if picked else (72 if active else 144), 0, 72, 132))
	# Keep all 30 by 42 source pixels. Only move by whole pixels.
	var lift := 4 if picked else (3 if over and active else 0)
	var pos := at + Vector2(20, 27 - lift)
	for z in [3, 2, 1]:
		var p := pos + Vector2(z, z + 1)
		cv.draw_colored_polygon(h.cut_rect(Rect2(p, Vector2(30, 42)), 2), Color("#0a0816"))
		cv.draw_rect(Rect2(p + Vector2(2, 40), Vector2(26, 1)), tint.darkened(0.32 + z * 0.14))
	g._draw_back(Rect2(pos, Vector2(30, 42)), Color.WHITE if active else Color(0.63, 0.62, 0.74), "deck_" + id)
	cv.draw_colored_polygon(h.cut_rect(Rect2(at + Vector2(4, 4), Vector2(13, 14)), 3), Color("#110d20"))
	h.txt_c(at.x+11, at.y+6, str(i+1), "micro", GOLD if picked else COOL)
	var won := int(h.best.get("cards_won_" + id, 0)) > 0
	if won:
		g._suit(1, at + Vector2(61, 11), 4.0, GOLD)
	if not active:
		cv.draw_texture(Lock, at + Vector2(28, 65))
	elif picked or over:
		_shine(cv, pos + Vector2(29, 1), GOLD, fposmod(g.clock + i*0.4, 2.8))
		_shine(cv, at + Vector2(13, 52), tint, fposmod(g.clock + i*0.4 + 1.3, 2.8))
	var title: String = Words.t(str(g.DECKS[id][0]).trim_suffix(" Deck")) if active else "Locked"
	var large: bool = h.touch and h.width(title,"body") <= 66
	var face := "body" if large else ("label" if h.width(title, "label") <= 70 else "micro")
	h.txt_c(at.x+36, at.y+(84 if large else 87), title, face, GOLD if picked else (WHITE if active else COOL))
	var text := "Select"
	if not active:
		var left := i - wins
		text = Words.t("1 more win") if left == 1 else Words.t("%d more wins") % left
	elif picked:
		text = Words.t("Selected")
	elif g._oath_won(id) > 0:
		text = Words.t("Oath %d won") % g._oath_won(id)
	elif won:
		text = Words.t("Won")
	large = h.touch and h.width(text, "body") <= (50 if picked else 60)
	face = "body" if large else ("label" if h.width(text, "label") <= (50 if picked else 66) else "micro")
	var y := at.y + (105 if large else 106)
	if picked:
		# Centre the check and its translation together inside the gold rim.
		var x := roundf(at.x + 36 - (h.width(text, face) + 12) / 2.0)
		var tick := Vector2(x + 1, at.y + 113)
		cv.draw_polyline(PackedVector2Array([tick, tick + Vector2(3, 3), tick + Vector2(8, -3)]), GOLD, 2.0)
		h.txt(Vector2(x + 12, y), text, face, GOLD)
	else:
		h.txt_c(at.x + 36, y, text, face, tint if active else WHITE)


# Stretch plain sky on either side of the centre star. The panels have no centre ornament.
static func _widen(cv: CanvasItem, tex: Texture2D, at: Vector2, extra: float, centre := 0.0) -> void:
	if extra == 0:
		cv.draw_texture(tex, at)
		return
	var size := tex.get_size()
	var wing := (size.x - centre) / 2
	var fixed := Vector2(wing, size.y)
	cv.draw_texture_rect_region(tex, Rect2(at, fixed), Rect2(Vector2.ZERO, fixed))
	cv.draw_texture_rect_region(tex, Rect2(at.x + wing, at.y, extra + centre, size.y), Rect2(wing, 0, 1, size.y))
	if centre > 0:
		cv.draw_texture_rect_region(tex, Rect2(at.x + wing + extra / 2, at.y, centre, size.y), Rect2(wing, 0, centre, size.y))
	cv.draw_texture_rect_region(tex, Rect2(at.x + wing + centre + extra, at.y, wing, size.y), Rect2(wing + centre, 0, wing, size.y))


static func _panel(g, pos: Vector2, badge: int, title: String, rules: String, color: Color, extra: float) -> void:
	var h = g.host
	var cv: CanvasItem = h.canvas
	_widen(cv, Details, pos, extra)
	cv.draw_texture_rect_region(Badges, Rect2(pos+Vector2(6, 3), Vector2(24, 24)), Rect2(badge*24, 0, 24, 24))
	h.txt(pos + Vector2(35, 5), title, "strong" if h.width(title,"strong") <= extra + (248 if badge == 0 else 135) else "label", color)
	rules = Words.t(rules)
	var rows := rules.split("\n", false)
	var face := "label"
	var w := 276.0 + extra
	# Prefer a larger face, but leave room for all of the unlocked oath rules.
	if h.touch:
		rows = PackedStringArray([rules.replace("\n", " ")])
		face = "read" if h.lines(w, rows[0], "read") <= 3 else "body"
	var n := 0
	for row in rows:
		n += h.lines(w, row, face)
	var y := pos.y + (34.0 if n < 3 else 29.0)
	for row in rows:
		var note := row.begins_with("Includes Oath")
		y = h.wrap(Vector2(pos.x+12, y), w, row, "label" if note else face, COOL if note else WHITE, 17.0 if h.touch else 15.0)


static func _mode(g, at: Vector2, top: int, extra: float) -> void:
	var h = g.host
	var cv: CanvasItem = h.canvas
	var k: int = mini(g.oath_sel, top)
	var title := "Classic" if k == 0 else Words.t(g.OATHS[k][0])
	var desc: String = Words.t(OATH_TEXT[k]) if k < OATH_TEXT.size() else Words.t(g.OATHS[k][1])
	if k >= 2:
		desc += Words.t("\nIncludes Oath 1.") if k == 2 else Words.t("\nIncludes Oaths 1-%d.") % (k-1)
	var pos := at+Vector2(312+extra, 188)
	_panel(g,pos,1 if k == 0 else 2,title,desc,Color("#ffa480") if k else GOLD, extra)
	if k > 0:
		var l := pos + Vector2(178+extra, 5)
		Buttons.draw(h,g.clock,"oath_down",Rect2(l-Vector2(8,3),Vector2(40,26)) if h.touch else Rect2(l,Vector2(32,20)),"<",false,k>1)
		Buttons.draw(h,g.clock,"oath_up",Rect2(l+Vector2(82,-3),Vector2(40,26)) if h.touch else Rect2(l+Vector2(82,0),Vector2(32,20)),">",false,k<top)
		h.txt_c(l.x+57,l.y-2,Words.t("Oath %d") % k,"label",GOLD)
		for i in g.OATHS.size()-1:
			cv.draw_rect(Rect2(l+Vector2(36+i*7,16),Vector2(5,2)),GOLD if i<k else (COOL if i<top else Color("#57506a")))
	if top >= 1:
		var toggle := Rect2(at+Vector2(10,284),Vector2(143,24))
		var lit: bool = h.hover == "hunt_toggle"
		var state := 1 if k>0 else (2 if lit else 0)
		Frames.cell(cv,"checkbox",Rect2(toggle.position+Vector2(3,6),Vector2(12,12)),state)
		h.txt(toggle.position+Vector2(21,2),"The Hunt" if h.touch else "The Hunt  [H]","body",GOLD if k>0 or lit else WHITE)
		h.hits.append(["hunt_toggle",toggle.grow(6) if h.touch else toggle,true])
	else:
		h.txt(at+Vector2(11,287),"Win to unlock the Hunt." if h.touch else "Win a run to unlock the Hunt.","body" if h.touch else "label",COOL)


static func draw(g, area: Rect2) -> void:
	var h = g.host
	var cv: CanvasItem = h.canvas
	var extra := floorf((area.size.x - 620) / 2)
	var at := (area.get_center()-Vector2(310+extra,161.5)).round()
	_widen(cv, Backdrop, at, 2*extra, 16.0)
	_canopy(cv, at, Backdrop.get_width() + 2 * extra)
	var ids: Array = g.DECKS.keys()
	var wins: int = g._wins()
	var count := mini(ids.size(),wins+1)
	h.txt_c(at.x+310+extra,at.y+6,"CHOOSE YOUR DECK","strong",GOLD)
	var sub := "Win a run to unlock the next deck." if count<ids.size() else Words.t("All %d decks unlocked") % count
	var top: int = g._oath_open()
	if g.oath_sel > 0 and top > 0:
		sub = Words.t("All unlocked decks can play up to Oath %d.") % top
	# Long translations need to sit below the tips of the title ornament.
	var sub_face := "read" if h.touch else "label"
	var sub_y := 27 if h.width(sub, sub_face) > 228 + 2 * extra else (23 if h.touch else 25)
	h.txt_c(at.x + 310 + extra, at.y + sub_y, sub, sub_face, WHITE)
	var show: String = g.deck_sel
	for i in ids.size():
		var id := str(ids[i])
		if h.hover == "deck/%d"%i and g._deck_open(id):
			show = id
		_tile(g,at+Vector2(8+i*76+roundf(extra*2*i/(ids.size()-1)),48),i,id,wins)
	var caption: String = Words.t(g.DECKS[show][0])
	if show != g.deck_sel:
		caption += Words.t("  (preview)")
	_panel(g,at+Vector2(8,188),0,caption,str(RULES.get(show,Words.t(g.DECKS[show][1]))),Color(TINTS[maxi(0,THEMES.find(show))]),extra)
	_mode(g,at,top,extra)
	var button_size := Vector2(118+minf(48,extra), 36 if h.touch else 20)
	var button_y := 296 - button_size.y / 2
	Buttons.draw(h,g.clock,"deck_go",Rect2(at+Vector2(310+extra-button_size.x/2,button_y),button_size),"New Game",true)
	Buttons.draw(h,g.clock,"book",Rect2(at+Vector2(611+extra*2-button_size.x,button_y),button_size),Words.t("Grimoire  %d/%d") % [g._book_found(),g._book_total()])
	if g.hunt_story >= 0:
		h.hits.clear()
		g._draw_hunt_story(area)
