extends SceneTree
## Run headless with --script res://tools/dev/dealer_hands_check.gd after importing the game.
## These dealers share one finger tap. Aurelith repeats it in each of her four forms.
const Timing := preload("res://scripts/glimmer_dealer_timing.gd")
const DEALERS := ["thorn_queen", "winter_king", "glamourer", "puck", "moth_queen", "spider", "coin_hag", "changeling", "queen"]
var failed := 0
var frames := 0


func clean_hand(image: Image, origin: Vector2i, ink: Color) -> bool:
	# Below the cuffs, only the outline should meet the table. Reject a dangling
	# vertical pixel as well, even when it uses the correct outline color.
	var found := false
	for y in range(origin.y + 118, origin.y + 126):
		for x in range(origin.x - 10, origin.x + 11):
			var pixel := image.get_pixel(x, y)
			if pixel.a == 0:
				continue
			found = true
			var left := image.get_pixel(x - 1, y).a == 0
			var right := image.get_pixel(x + 1, y).a == 0
			var below := image.get_pixel(x, y + 1).a == 0
			if below and left and right:
				return false
			if pixel != ink and (below or left or right or image.get_pixel(x, y - 1).a == 0):
				return false
	return found


func check_sheet(id: String, layout: String, inset: int) -> void:
	var info: Dictionary = Timing.DEALERS[id]
	var path := "res://art/arcade/dealers/%s/%s.png" % [id, layout]
	var texture := load(path) as Texture2D
	var image := texture.get_image() if texture else null
	if image == null or image.is_empty():
		printerr("Missing dealer sheet ", path)
		failed += 1
		return
	var width := int(info.cell[0])
	for name in info.clips:
		if not name.ends_with("fidget"):
			continue
		var clip: Array = info.clips[name]
		var y := int(clip[0]) * int(info.cell[1])
		for frame in clip[2].size():
			frames += 1
			for side in [-1, 1]:
				# Sample each hand separately from the first pose. The Changeling has two palettes.
				var ink := image.get_pixel(width / 2 + side * (30 - inset), y + 124)
				var center := Vector2i(frame * width + width / 2 + side * (27 - inset), y)
				if ink.a != 1 or not clean_hand(image, center, ink):
					failed += 1
					printerr("Broken outline at ", [id, layout, name, frame + 1, side])


func _initialize() -> void:
	for id in DEALERS:
		check_sheet(id, "table", 0)
		# In the alternate layout the queens fold their hands instead of tapping.
		if id not in ["queen", "thorn_queen"]:
			check_sheet(id, "resting", 12)
	print("Finger taps checked ", frames, " frames, ", failed, " hand errors")
	quit(0 if failed == 0 and frames == 304 else 1)
