extends SceneTree
# tools/dev: the run's end screens, BANKRUPT then VICTORY (Classic, then the Hunt's caption), as
# user://shot_bankrupt*.png, user://shot_victory.png and user://shot_victory_hunt.png.
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 \
#     --audio-driver Dummy --script res://tools/dev/bankrupt_shot.gd --path .

var main
var frame := 0


func _initialize() -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)


func _process(_delta: float) -> bool:
	var g = main.host.game
	if g == null:
		return false                  # (the splash runs first; the game turns up after it)
	frame += 1
	if frame == 90:
		g._opening_close()
		g._fresh_run()
		g._begin_round()
	if frame == 150:
		g.phase = "over"
		g.over_at = g.clock
		g.over_why = g._over_line()
	if frame == 160:
		_shot("user://shot_bankrupt_early.png")
	if frame == 240:
		_shot("user://shot_bankrupt.png")
	if frame == 250:
		g.phase = "won"
		g.over_at = g.clock
	if frame == 340:
		_shot("user://shot_victory.png")
		g.oath = 1
		g.over_at = g.clock
	if frame == 430:
		_shot("user://shot_victory_hunt.png")
		return true
	return false


func _shot(path: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))
