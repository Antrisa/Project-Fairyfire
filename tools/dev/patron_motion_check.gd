extends SceneTree
# Run after --import with --headless --script res://tools/dev/patron_motion_check.gd.
# Inspect source pixels as well as the actual resource paths used at runtime.
const Game := preload("res://scripts/arcade_cards.gd")
const Motion := preload("res://scripts/patron_motion.gd")
var errors := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		push_error(what)


func _initialize() -> void:
	_check(Motion.pose_index(0.0) == 0 and Motion.pose_index(1.0) == 0, "Resting pose")
	for i in Motion.FRAMES:
		_check(Motion.pose_index((i + 0.5) / Motion.FRAMES) == i, "Incorrect pose %d" % i)
	for id: String in Game.PATRONS:
		_check(Motion.supports(id), id + " has no imported sheet")
		var sheet := Image.load_from_file(Motion.FOLDER + id + ".png")
		var portrait := Image.load_from_file("res://art/arcade/patrons/%s_big.png" % id)
		if sheet == null or portrait == null:
			_check(false, "Missing source artwork for " + id)
			continue
		sheet.convert(Image.FORMAT_RGBA8)
		portrait.convert(Image.FORMAT_RGBA8)
		_check(sheet.get_size() == Vector2i(60 * Motion.FRAMES + 128, 90), "Bad sheet size for " + id)
		var idle := sheet.get_region(Rect2i(0, 0, 60, 84))
		_check(idle.get_region(Rect2i(0, 16, 60, 52)).get_data() == portrait.get_data(), "Changed portrait for " + id)
		var last := sheet.get_region(Rect2i((Motion.FRAMES - 1) * 60, 0, 60, 84))
		_check(idle.get_data() == last.get_data(), "Does not settle for " + id)
		var poses := {}
		for i in Motion.FRAMES:
			var center := sheet.get_region(Rect2i(i * 60 + 6, 16, 48, 52))
			poses[hash(center.get_data())] = true
		_check(poses.size() >= 6, "Too little motion inside " + id)
		for i in 2:
			var trim := sheet.get_region(Rect2i(Motion.FRAMES * 60 + i * 64, 0, 64, 90))
			_check(trim.get_used_rect().has_area(), "Missing border for " + id)
			_check(not trim.get_region(Rect2i(2, 18, 60, 52)).get_used_rect().has_area(), "Border obscures " + id)
	print("Patron motion checks for %d cards, %d failures" % [Game.PATRONS.size(), errors])
	quit(1 if errors else 0)
