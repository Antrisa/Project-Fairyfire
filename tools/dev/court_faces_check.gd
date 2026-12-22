extends SceneTree
## Headless check for reversible portrait art and readable, two-ended ranks.
const Art := preload("res://scripts/card_readout.gd")
var errors := 0
var seen := {}


func _check(ok: bool, label: String) -> void:
	if not ok:
		if errors < 5:
			printerr(label)
		errors += 1


func _check_face(rank: int, suit: int, shadow: bool, bottom: bool) -> Image:
	var face := Art._court_half(rank, suit, shadow, bottom)
	_check(face.get_size() == Vector2i(30, 21), "Half dimensions")
	if bottom:
		face.flip_x()
		face.flip_y()
	for y in 21:
		for x in 30:
			var cut := mini(x, 29 - x) + y < 3
			_check((face.get_pixel(x, y).a == 0) == cut, "Corner shape")
	var ink := Color.hex((Art.SEASON[suit][4 if bottom or shadow else 3] << 8) | 255)
	for y in 8:
		for x in 6:
			var glyph: bool = Art.FACES[rank - 11][y][x] == "1"
			_check((face.get_pixel(x + (6 if shadow else 3), y + 3) == ink) == glyph, "Occluded rank")
	var sign := Color("#ffaba5")
	for x in range(2, 6):
		_check((face.get_pixel(x, 6) == sign) == (shadow and x in [3, 4]), "Minus sign spacing")
	return face


func _same_character(day: Image, night: Image, figure: int) -> void:
	# A regular bottom becomes a Shadow top, and vice versa. Compare only
	# the character pixels because the sky, frame and lighting also change.
	var rows: Array = Art.FIGURES[figure]
	_check(rows.size() == 18, "Portrait height")
	for y in 15:
		_check(rows[y].length() == 19, "Portrait width")
		for x in 19:
			var key: String = rows[y][x]
			if key == ".":
				continue
			var lit := day.get_pixel(9 + x, y + 2)
			var dim := night.get_pixel(9 + x, y + 2)
			var expected := Color("#100c20") if key == "X" else lit.lerp(Color("#1c113b"), 0.1)
			_check(absf(expected.r - dim.r) < 0.005 and absf(expected.g - dim.g) < 0.005 and absf(expected.b - dim.b) < 0.005, "Wrong Shadow portrait")


func _initialize() -> void:
	for suit in 4:
		for rank in range(11, 14):
			var top := _check_face(rank, suit, false, false)
			var bottom := _check_face(rank, suit, false, true)
			var shadow_top := _check_face(rank, suit, true, false)
			var shadow_bottom := _check_face(rank, suit, true, true)
			_same_character(top, shadow_bottom, rank - 11)
			_same_character(bottom, shadow_top, rank - 11 + 3)
			for face in [top, shadow_top]:
				seen[hash(face.get_data())] = true
	_check(seen.size() == 24, "Duplicate cards")
	print("Court faces ", "PASS" if errors == 0 else "FAIL", " | ", seen.size(), " distinct cards | ", errors, " errors")
	quit(0 if errors == 0 else 1)
