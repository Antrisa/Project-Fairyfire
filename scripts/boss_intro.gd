extends RefCounted
const Words := preload("res://scripts/words.gd")
# Keep the original 320 x 72 pixel art on the same grid as the dealer and
# cards. The animated trim and native-resolution lettering are separate.
const FACE := preload("res://art/fonts/Cinzel.ttf")
const PLATES := "res://art/arcade/ui/boss_titles/title_%s.png"
const HALF := 180.0
enum Mote { STAR, SNOW, FEATHER, PETAL, LEAF, DROP, MOTH, SHARD, MOON }

# The third field is the clean column between each crest and the old name.
# It varies with the artwork, especially the raven's wing and Glaistig's hills.
const TITLES := {
	"queen":        ["AURELITH",   "THE GILDED QUEEN",     54, Color("ffca56"), Mote.STAR],
	"shadow_queen": ["AURELITH",   "THE SHADOW QUEEN",     54, Color("c087ff"), Mote.SHARD],
	"huntress":     ["MINI BOSS",  "THE HUNTRESS",         61, Color("b0e874"), Mote.LEAF],
	"spinner":      ["MINI BOSS",  "HABETROT THE SPINNER", 46, Color("ff9fbb"), Mote.SHARD],
	"bean_nighe":   ["MINI BOSS",  "THE BEAN NIGHE",       73, Color("65ecff"), Mote.DROP],
	"glaistig":     ["MINI BOSS",  "THE GLAISTIG",         84, Color("f0b164"), Mote.PETAL],
	"cailleach":    ["FINAL BOSS", "THE CAILLEACH",        58, Color("78caff"), Mote.SNOW],
	"morrigan":     ["FINAL BOSS", "THE MORRIGAN",         83, Color("ff434f"), Mote.FEATHER],
	"erl_queen":    ["FINAL BOSS", "THE ERL-QUEEN",        77, Color("a9afff"), Mote.MOON],
	"moth_empress": ["FINAL BOSS", "THE MOTH EMPRESS",     56, Color("ff9e37"), Mote.MOTH],
}

# Tiny ink and highlight sprites, one design pixel to one felt pixel.
const MOTES := [
	["...+...", "...#...", "..+#+..", "+##@##+", "..+#+..", "...#...", "...+..."],
	["....#....", ".+..#..+.", "..#+++#..", "..+#@#+..", "###@@@###", "..+#@#+..", "..#+++#..", ".+..#..+.", "....#...."],
	["......+++", "....++##+", "...+##@#.", "..+##@++.", "..+#@##+.", ".++@++...", ".+@#++...", ".#.......", "+........"],
	["...++..", "..+#@+.", ".+#@@+.", ".+##@+.", ".+#++..", "..#+...", "..+...."],
	["......++", "...+++#.", "..+##@+.", ".+##@#+.", ".+#@##+.", ".+@++...", ".#......", "+......."],
	["...#...", "...#...", "..+@+..", "..+#+..", ".+@##+.", ".+@##+.", ".+###+.", "..+++.."],
	["++.....++", "+#@...@#+", "+###@###+", ".++#@#++.", "...+@+...", "..+#@#+..", ".+#+@+#+.", "..+...+.."],
	["...@...", "..#@+..", "..#@+..", ".##@++.", ".##@++.", "..#@+..", "..#@+..", "...#..."],
	["..###..", ".#@....", "+@.....", "+@.....", "+@.....", ".+#...#", "..+++#."],
]


func _sprite(rows: Array) -> Texture2D:
	var pixels := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			match rows[y][x]:
				"+": pixels.set_pixel(x, y, Color("6a486d"))
				"#": pixels.set_pixel(x, y, Color("ddd4f7"))
				"@": pixels.set_pixel(x, y, Color.WHITE)
	return ImageTexture.create_from_image(pixels)


var font := FontVariation.new()
var plate: Texture2D
var glint: Texture2D
var drift: Texture2D
var cut: int
var silk_trails: bool
var accent: Color
var mote: int
var label: String
var title: String
var label_x := PackedFloat32Array()
var title_x := PackedFloat32Array()
var label_size: int
var title_size: int
var scale := 0.0


func _init() -> void:
	font.base_font = FACE
	font.fallbacks = Words.EAST_ASIAN
	font.variation_opentype = {"weight": 700}


func prepare(id: String, fallback_name: String = "", final: bool = false) -> void:
	var style: Array = TITLES.get(id, [])
	if style.is_empty():
		id = "queen"
		style = ["FINAL BOSS" if final else "MINI BOSS", fallback_name.to_upper(), 54, Color("ffca56"), Mote.STAR]
	plate = load(PLATES % id)
	label = Words.t(style[0])
	title = Words.t(style[1])
	cut = style[2]
	accent = style[3]
	mote = style[4]
	silk_trails = id == "spinner"
	if glint == null:
		glint = _sprite(MOTES[Mote.STAR])
	drift = glint if mote == Mote.STAR else _sprite(MOTES[mote])
	scale = 0.0


func _layout(s: String, offsets: PackedFloat32Array, size: float, spacing: float, width: float) -> int:
	var px := roundi(size * scale)
	var gap := spacing * scale
	offsets.resize(s.length())
	while px > 0:
		var pen := 0.0
		for i in s.length():
			offsets[i] = pen
			pen += font.get_char_size(s.unicode_at(i), px).x + gap
		var length := pen - gap
		if length <= width * scale or px <= 8:
			for i in s.length():
				offsets[i] = roundf(offsets[i] - length * 0.5)
			break
		px = mini(px - 1, floori(px * width * scale / length))
	return maxi(px, 1)


func _lettering(cv: CanvasItem, center: Vector2, t: float, alpha: float) -> void:
	# Desktop stretch is applied by the viewport. The phone instead scales
	# the table's canvas inside its safe area, so take both into account.
	var stretch := cv.get_viewport().get_stretch_transform().get_scale().x
	var pixels := maxf(1.0, stretch * cv.get_global_transform_with_canvas().get_scale().x)
	if not is_equal_approx(scale, pixels):
		scale = pixels
		label_size = _layout(label, label_x, 10, 1.45, 62)
		title_size = _layout(title, title_x, 23, 0.64, minf(207, (HALF - cut) * 2 - 8))
	cv.draw_set_transform((center * scale).round() / scale, 0.0, Vector2.ONE / scale)
	var gold := Color("ffe6a7").lerp(accent, 0.26)
	var ink := Color("fff5df").lerp(accent, 0.14)
	var small := alpha * smoothstep(0.13, 0.4, t)
	for i in label.length():
		if label[i] != " ":
			cv.draw_char(font, Vector2(label_x[i], roundf(-14.4 * scale)), label[i], label_size, Color(gold, small), 1.0)
	var sweep := lerpf(-140, 140, smoothstep(0.52, 1.55, t))
	var baseline := (0.65 if mote == Mote.MOON else 1.55) * scale + title_size * 0.37
	for i in title.length():
		if title[i] == " ":
			continue
		var x := title_x[i] / scale
		var delay := 0.19 + absf(x) * 0.0023
		var appear := smoothstep(delay, delay + 0.26, t)
		if appear <= 0.0:
			continue
		var p := Vector2(title_x[i], roundf(baseline + 3.0 * scale * (1.0 - appear)))
		var a := alpha * appear
		var light := 1.0 - smoothstep(0.0, 35.0, absf(x - sweep))
		var color := accent.lerp(ink, appear).lerp(Color.WHITE, light)
		cv.draw_char(font, p + Vector2(0, maxf(1, roundf(scale * 0.8))), title[i], title_size, Color(accent.darkened(0.66), a), 1.0)
		cv.draw_char(font, p, title[i], title_size, Color(color, a), 1.0)
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Slice the two lettered bands out of the source, even during the fade.
# Expand only flat trim columns. A crest never scales, stretches or blurs.
func _piece(cv: CanvasItem, c: Vector2, reach: float, ink: Color, src: Rect2, x: float, fill: float = 0.0) -> void:
	var width := fill if fill > 0.0 else src.size.x
	var left := maxf(x, -reach)
	var right := minf(x + width, reach)
	if right <= left:
		return
	var dst := Rect2(c.x + left, c.y - 36 + src.position.y, right - left, src.size.y)
	if fill == 0:
		src.position.x += left - x
		src.size.x = right - left
	cv.draw_texture_rect_region(plate, dst, src, ink)


func _rim(cv: CanvasItem, c: Vector2, w: float, ink: Color, y: int, h: int, side: int) -> void:
	var gap := HALF - 160
	_piece(cv, c, w, ink, Rect2(0, y, side, h), -HALF)
	_piece(cv, c, w, ink, Rect2(side, y, 1, h), -HALF + side, gap)
	_piece(cv, c, w, ink, Rect2(319 - side, y, 1, h), 160 - side, gap)
	_piece(cv, c, w, ink, Rect2(320 - side, y, side, h), HALF - side)


func _plate(cv: CanvasItem, c: Vector2, w: float, ink: Color) -> void:
	_rim(cv, c, w, ink, 0, 27, 76)
	_piece(cv, c, w, ink, Rect2(76, 0, 168, 15), -84)
	var gap := 39 if label == Words.t("FINAL BOSS") else 34
	_piece(cv, c, w, ink, Rect2(76, 15, 84 - gap, 8), -84)
	_piece(cv, c, w, ink, Rect2(160 - gap, 15, 1, 8), -gap, 2 * gap)
	_piece(cv, c, w, ink, Rect2(160 + gap, 15, 84 - gap, 8), gap)
	_piece(cv, c, w, ink, Rect2(76, 23, 168, 4), -84)
	_piece(cv, c, w, ink, Rect2(0, 27, cut, 20), -HALF)
	_piece(cv, c, w, ink, Rect2(cut, 27, 1, 20), cut - HALF, 2 * (HALF - cut))
	_piece(cv, c, w, ink, Rect2(320 - cut, 27, cut, 20), HALF - cut)
	_rim(cv, c, w, ink, 47, 25, 95)
	_piece(cv, c, w, ink, Rect2(95, 47, 130, 25), -65)


func _spark(cv: CanvasItem, at: Vector2, power: float, tint: Color, large: bool = false) -> void:
	if power <= 0.0:
		return
	var p := at.round()
	if large:
		cv.draw_texture_rect(glint, Rect2(p - Vector2(7, 7), Vector2(14, 14)), false, Color(tint, power * 0.48))
	cv.draw_texture(glint, p - Vector2(3, 3), Color(tint, power))
	cv.draw_rect(Rect2(p, Vector2.ONE), Color(Color.WHITE, power))


func _unfurl(cv: CanvasItem, c: Vector2, t: float, alpha: float) -> void:
	var u := smoothstep(0.025, 0.53, t)
	var reach := HALF * u
	var flash := sin(PI * u) * alpha
	_plate(cv, c, reach, Color(Color.WHITE, alpha * smoothstep(0.0, 0.14, t)))
	if flash <= 0.001:
		return
	var bright := accent.lerp(Color.WHITE, 0.72)
	for side in [-1, 1]:
		var edge := (c + Vector2(side * reach, 0)).round()
		for i in 4:
			var h := 42 - i * 5
			cv.draw_rect(Rect2(edge - Vector2(i, h * 0.5), Vector2(i * 2 + 1, h)), Color(accent, 0.28 * flash))
		cv.draw_rect(Rect2(edge - Vector2(0, 21), Vector2(1, 42)), Color(bright, flash))
		cv.draw_rect(Rect2(edge - Vector2(19, 0), Vector2(39, 1)), Color(bright, flash))
		_spark(cv, edge, flash, bright, true)
		for dy in [-17, 17]:
			_spark(cv, edge + Vector2(0, dy), flash, bright)

# Time-based motion never rolls game RNG. Keep the effects outside the name.
func _magic(cv: CanvasItem, c: Vector2, t: float, alpha: float) -> void:
	var a := alpha * smoothstep(0.22, 0.6, t)
	if a <= 0:
		return
	var light := accent.lerp(Color.WHITE, 0.42)
	var rising := mote in [Mote.STAR, Mote.MOON, Mote.MOTH, Mote.SHARD]
	for i in 18:
		var side := 1 if i % 2 else -1
		var u := fposmod(t * (0.51 + 0.07 * (i % 4)) + i * 0.382, 1)
		var y := lerpf(29, -58, u) if rising else lerpf(-57, 28, u)
		var x := 125 + (i * 29) % 66 + 21 * u
		var wave := sin(u * 5 + i)
		if mote == Mote.DROP:
			y = -57 + 85 * u * u
		var p := (c + Vector2(side * (x + 9 * wave), y)).round()
		var strength := a * sin(u * PI)
		if side > 0:
			strength *= smoothstep(-39, -29, y)  # clear of the shoe count
		if i % 3 == 0 or mote == Mote.STAR:
			_spark(cv, p, strength, light)
		else:
			var tint := accent if i % 4 else light
			var sprite_size := drift.get_size()
			if mote == Mote.MOTH:
				sprite_size.x = roundf(3.0 + 6.0 * absf(cos(t * 14 + i)))
			var flip := mote in [Mote.FEATHER, Mote.PETAL, Mote.LEAF]
			if flip:
				sprite_size.x = roundf(sprite_size.x * (0.18 + 0.82 * absf(wave)))
			cv.draw_set_transform(p, 0.0, Vector2(-1 if flip and wave < 0 else 1, 1))
			cv.draw_texture_rect(drift, Rect2((-sprite_size * 0.5).round(), sprite_size), false, Color(tint, strength))
			cv.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for side in [-1, 1]:
		var sweep := smoothstep(0.47, 1.59, t)
		var shine := sin(sweep * PI) * a
		var x: float = side * lerpf(-108, 108, sweep)
		var p := (c + Vector2(x, -23 if side < 0 else 19)).round()
		_spark(cv, p, shine, light, true)
		_spark(cv, c + Vector2(148 * side, -14), a * sin(PI * smoothstep(0.38, 0.99, t)), Color("ffedad"), true)
		if silk_trails:
			for i in 65:
				var at := c + Vector2(4 * i - 128, side * (25 + 3 * sin(i * 0.18 + t * 4)))
				cv.draw_rect(Rect2(at.round(), Vector2(4, 1)), Color(light, a * 0.62))
		var pulse := 0.54 + 0.43 * cos(5.6 * t + side)
		_spark(cv, c + Vector2(0, -28 if side < 0 else 24), a * pulse, light, true)


func draw(cv: CanvasItem, center: Vector2, t: float, alpha: float) -> void:
	if t <= 0.0 or alpha <= 0.0 or plate == null:
		return
	_unfurl(cv, center, t, alpha)
	_magic(cv, center, t, alpha)
	_lettering(cv, center, t, alpha)
	_spark(cv, center, alpha * sin(PI * smoothstep(0.0, 0.29, t)), Color("fff2c4"), true)
