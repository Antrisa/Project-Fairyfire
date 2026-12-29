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


# The portraits share a 19 by 18 grid, anchored to the far edge of the card.
# Dots leave the sky visible. Reserve a gutter for the rank and suit.
const KNAVE := [
	".............Gg++G.",
	"...........Gg++GG..",
	".......XXXXg+gG....",
	".....XbbbbaGgX.....",
	"....XbbbaaGaaaX....",
	"...XbbaaAG+GaaaX...",
	"...XaaaGGg+GAAAAX..",
	"...XbbbaAGGAAAAAX..",
	"....XhhHsShhHhX....",
	".XXXHhSSSSSSShHXXX.",
	".XWsHXXHSSSHXXHsWX.",
	"..XsSSEXaSSaXESSX..",
	"...XsSPSSsSSSPSX...",
	"....XssSSSSSMsX....",
	".....XssSMMMsX.....",
	"....XabXsSSsXbaX...",
	"..XXbaAXXssXXAabXX.",
	".XbabaaAG++GAaaabaX",
]
const QUEEN := [
	".........G.........",
	".....G..G+G..G.....",
	"....G+Gg+g+gG+G....",
	"....Ggg+B+B+ggG....",
	"....XGgGgBgGgGX....",
	"...XihhhHGHhhhiX...",
	"...XihHssSssHhiX...",
	"...XihSSSSSSShiX...",
	"...XihSSSSSSShiX...",
	".XXihXXXSSSXXXhiXX.",
	".XWsHEXaSSSaXEHsWX.",
	"..XghSPSSsSSSPhgX..",
	"..X+hsSSSSSSSsh+X..",
	"..XihHsSMMMSsHhiX..",
	".XhihHXsSSSsXHhihX.",
	".XihibAXsssXAbihiX.",
	".XhhXaWwGgGwWaXhhX.",
	"XAhXbaaA+B+AaaXhAX.",
]
const KING := [
	".....g...G...g.....",
	"...G.G..G+G..G.G...",
	"...Gg+gGg+gGg+gG...",
	"...GgbgggBgggbgG...",
	"...GgagggBgggagG...",
	"...XGg+g+g+g+gGX...",
	"...XwWGGGGGGGWwX...",
	"...XwWSsssssSWwX...",
	"...XwSSSSSSSSSwX...",
	".XXwwwWWSSSWWwwwXX.",
	".XWsWHXXSSSXXHWsWX.",
	"..XswSPsSSSsPSwsX..",
	"...XwWWsSSsWWWwX...",
	"...XwWWwMMMwWWwX...",
	"..XAXwWwwWwwWwXAX..",
	".XbAaXwwWWWWwXaAbX.",
	"XbaGgaXwwWWwXagGabX",
	"XaG+GAAXwwwXAAG+GaX",
]
const FOOL := [
	"....XXX.....XXX....",
	"...XbbbX...XPPPXX..",
	"...XbaaXXgXXPPMMX..",
	"...XaAaaX+XPPMMMX..",
	"...XgXaaaPMMMXXMgX.",
	"...X+XaaaPPMMX..+..",
	"....XAAGggGMMX.....",
	"....XggG+GggggX....",
	"....XHWWwwWWHHX....",
	".XXXHWWWWWWWWWHXXX.",
	".XswWXWWHWHWWXWwsX.",
	"..XsWWHXWWWXHWWsX..",
	"...XWPPWWMWWPPWX...",
	"....XWMWWWWWMwX....",
	".....XwMMMMMwX.....",
	"...XwwXwwwwwXwwX...",
	"..XWWWWXwwwXWWWWX..",
	".XaaAWWwGgGwWWPPMX.",
]
const WITCH := [
	"............XXXX...",
	".........XXabaaX...",
	".......XXbbaAAXX...",
	"......XbbaAAX......",
	".....XbbbaaaAX.....",
	"....XbbaaaaaAAX....",
	"....XGGGGg+gGGX....",
	"...XaaaaaGgGaaaXX..",
	"...XbbaaAAAaaaAAAX.",
	"..XXHHuuUuuuHHXXX..",
	"..XihHXuuuuvXhhiX..",
	"..Xih+gXXuXg+hhiX..",
	"..XghuuuUuuuvhhgX..",
	".XX+huUUuuvuvHh+X..",
	".XihhHvXXXXWvHhhiX.",
	".XhhXHXvuuuvXHXhhX.",
	".XhXagAXvvvXAgahhX.",
	"XhXaaaAXXgXXAaaahhX",
]
const GOBLIN := [
	"....+....+....+....",
	"....Gg..gGg..gG....",
	"....gGgggagggGg....",
	"....Gg+gagaG+gG....",
	"....XGGgggggGGX....",
	"....XvvuuUuuvvX....",
	"....XvuuuuuuuvX....",
	"...XvUuuuuvuuuvX...",
	"...XuXXvuvuvXXuX...",
	".XXvu+XXuuuXX+uvXX.",
	".XUvu+gguUugg+uvUX.",
	"..XuvuuuUUUuuuvuX..",
	"...XuWvuuuuuvWuX...",
	"...XvuWXXXXXWuvX...",
	"...XXvuXWWWXuvXX...",
	"..XaAXvuuuuuvXAaX..",
	".XabgaXXvvvXXagbaX.",
	"XaaG+GAAXgXAAG+GaaX",
]
const FIGURES := [KNAVE, QUEEN, KING, FOOL, WITCH, GOBLIN]

# The backs, pips, wild cards and enchantments stay on their original paths.
# The two halves meet at the same center jewel after a 180 degree turn.
const FACES := [
	["111111", "000110", "000110", "000110", "000110", "110110", "110110", "011100"],
	["011110", "110011", "110011", "110011", "110011", "101011", "011110", "000111"],
	["110011", "110011", "110110", "111100", "111100", "110110", "110011", "110011"]
]
const BADGES := [
	["00011", "01211", "12211", "11110", "10000"],
	["10101", "01110", "11311", "01110", "10101"],
	["00100", "10201", "12221", "01210", "00100"],
	["00100", "01210", "12321", "01210", "00100"]
]
# Leaf, sun, maple, crystal. Dawn, horizon, night, dark rank, light
# rank, three cloth colors, two hair colors and the eye of the jewel.
const SEASON := [
	[0xd7ffbe, 0x83dba8, 0x17312c, 0x113d26, 0x9ffac7, 0x164236, 0x34713c, 0x82b950, 0x982f30, 0xf08355, 0x50c583],
	[0xfff2ba, 0xffc16b, 0x371a21, 0x713216, 0xffdb7c, 0x692c20, 0xbd5022, 0xf5a539, 0xc2541c, 0xffbc4a, 0xd97d13],
	[0xffc7ad, 0xdb7957, 0x41172e, 0x6d1936, 0xffb398, 0x4c1633, 0xac2d4c, 0xf66355, 0x691a36, 0xd03551, 0xcf3045],
	[0xe5f1ff, 0x91cffa, 0x192348, 0x1b3569, 0x9ce2ff, 0x202753, 0x315693, 0x79aff9, 0x6876a9, 0xfaf5ff, 0x5b9eff],
]
# At most 24 textures, one per rank, season and side.
static var court_textures := {}


static func _draw_rows(im: Image, rows: Array, x: int, y: int, inks: Dictionary) -> void:
	for j in rows.size():
		for i in rows[j].length():
			var key: String = rows[j][i]
			if inks.has(key):
				im.set_pixel(x + i, y + j, inks[key])


static func _court_half(rank: int, suit: int, neg: bool, flip: bool) -> Image:
	var other := flip != neg   # Shadows show the Fool, Witch or Goblin upright.
	var p: Array[Color] = []
	for n in SEASON[suit]:
		p.append(Color.hex((n << 8) | 255))
	var im := Image.create(30, 21, false, Image.FORMAT_RGBA8)
	var shade := Color("#150f24")
	var night: Color = Color("#1b1630") if neg else p[2]
	var paper: Color = night if flip or neg else p[0]
	var horizon: Color = paper.lerp(p[6], 0.39) if flip or neg else p[1]
	var ink: Color = p[4] if flip or neg else p[3]
	var outline := Color("#100d1d") if neg else Color("#38202e")
	var trim := Color("#6a48a8") if neg else Color("#986125")
	var gilt := Color("#b18de6") if neg else Color("#f1bb53")
	var glint := Color("#f4d4ff") if neg else Color("#fff1aa")
	for y in 21:
		for x in 30:
			var wall := mini(x, 29 - x)
			if wall + y < 3:
				continue
			var col: Color = paper
			if y >= 17 or (y >= 15 and x > 13) or (y >= 13 and x > 24):
				col = horizon
			elif (y >= 14 and x > 9) or (y == 16 and x < 8):
				col = paper.lerp(horizon, 0.4)
			if wall == 0 or y == 0 or wall + y == 3:
				col = outline
			elif wall == 1 or y == 1 or wall + y == 4:
				col = gilt if wall + y < 8 or y == 1 and x in [7, 12, 17, 22] else trim
			if wall + y == 4 and y > 0 and wall > 0:
				col = glint
			im.set_pixel(x, y, col)
	var actors := {
		"X": shade, "H": Color("#3d1c26"), "h": p[8], "i": p[9],
		"G": Color("#875122"), "g": Color("#e2a238"), "+": Color("#fff1ab"),
		"S": Color("#f9deca"), "s": Color("#e7967f"), "P": Color("#ed7079"),
		"M": Color("#85273a"), "W": Color("#fff9eb"), "w": Color("#bdb4cc"), "E": Color.WHITE,
		"A": p[5], "a": p[6], "b": p[7], "B": p[10],
		"v": Color("#31502e"), "u": Color("#73a649"), "U": Color("#c2e471")
	}
	if not other:
		var speck: Color = glint if neg else [Color("#e889b8"), Color("#e1ad2d"), Color("#cd5045"), Color("#fffdf7")][suit]
		if not neg:
			im.set_pixel(10, 4, speck)
			im.set_pixel(11, 5, speck)
		im.set_pixel(27, 7, speck)
		im.set_pixel(26, 8, speck)
		if not neg:
			im.set_pixel(9, 14, speck)
	else:
		if not neg:
			im.set_pixel(9, 15, p[7])
		im.set_pixel(27, 5, p[7])
		im.set_pixel(26, 6, p[6])
	if rank == 13 and not other:
		actors["w"] = Color("#afa1bc")
	if rank == 11 and not other:
		actors["h"] = Color("#834322")
	if other and rank == 12:
		actors["h"] = Color("#312044")
		actors["i"] = Color("#584978")
	if neg:
		for key in actors:
			actors[key] = actors[key].lerp(Color("#1c113b"), 0.10)
		actors["X"] = Color("#100c20")
	var folk: Array = FIGURES[rank - 11 + (3 if other else 0)]
	_draw_rows(im, folk, 9, 2, actors)
	var icon: Color = p[6] if not flip and not neg else p[4].lerp(p[6], 0.42)
	_draw_rows(im, FACES[rank - 11], 6 if neg else 3, 3, {"1": ink})
	_draw_rows(im, BADGES[suit], 4 if neg else 3, 12, {"1": ink, "2": icon, "3": Color("#fffdf7")})
	if neg:
		im.fill_rect(Rect2i(3, 6, 2, 1), Color("#ffaba5"))
	# The band continues onto the reverse figure.
	for x in range(2, 28):
		if x < 8:
			im.set_pixel(x, 18, trim)
			im.set_pixel(x, 19, gilt if x % 4 else glint)
			im.set_pixel(x, 20, trim)
		elif x < 12:
			im.set_pixel(x, 19, trim)
			im.set_pixel(x, 20, gilt)
		else:
			im.set_pixel(x, 20, trim if x < 21 else shade)
	_draw_rows(im, ["..XX..", ".XggX.", "Xg++gX", "XgBbgX"], 12, 17, {"X": shade, "g": gilt, "+": glint, "B": p[5], "b": p[7]})
	if flip:
		im.flip_x()
		im.flip_y()
	return im


# The table and the opening use the same cached portraits.
static func court_texture(rank: int, suit: int, neg: bool) -> Texture2D:
	var id := (rank - 11) + 3 * suit + (12 if neg else 0)
	if not court_textures.has(id):
		var im := Image.create(30, 42, false, Image.FORMAT_RGBA8)
		for bottom in [false, true]:
			var half := _court_half(rank, suit, neg, bottom)
			im.blit_rect(half, Rect2i(0, 0, 30, 21), Vector2i(0, 21 if bottom else 0))
		court_textures[id] = ImageTexture.create_from_image(im)
	return court_textures[id]


static func draw_court(cv: CanvasItem, at: Vector2, c: Dictionary) -> void:
	cv.draw_texture(court_texture(c.rank, c.suit, c.neg), at)

# Preserve the four seasons and the original fan's slot order, including
# its back. Build once at the same 30 x 42 grid as the cards on the felt.
static var fan_texture: Texture2D

static func opening_fan() -> Texture2D:
	if fan_texture == null:
		var source := preload("res://art/arcade/cards.png").get_image()
		var fan := Image.create(150, 42, false, Image.FORMAT_RGBA8)
		fan.blit_rect(source, Rect2i(0, 0, 30, 42), Vector2i.ZERO)
		fan.blit_rect(court_texture(13, 1, false).get_image(), Rect2i(0, 0, 30, 42), Vector2i(30, 0))
		fan.blit_rect(court_texture(12, 2, false).get_image(), Rect2i(0, 0, 30, 42), Vector2i(60, 0))
		fan.blit_rect(source, Rect2i(180, 126, 30, 42), Vector2i(90, 0))
		fan.blit_rect(source, Rect2i(0, 336, 30, 42), Vector2i(120, 0))
		fan_texture = ImageTexture.create_from_image(fan)
	return fan_texture
