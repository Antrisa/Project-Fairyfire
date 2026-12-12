extends SceneTree
# A quick look at the running game without a screen (tools/dev): boots main.tscn, saves the title and a dealt hand
# as user://shot_title.png and user://shot_table.png, and prints what loaded. Run with:
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 \
#     --script res://tools/dev/glimmer_shot.gd --path .
# (always under `timeout`: a failed assert hangs a headless run)

var main
var frame := 0


func _initialize() -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)


func _process(_delta: float) -> bool:
	frame += 1
	if frame == 90:
		_shot("user://shot_title.png")
		var g = main.host.game
		g._opening_close()
		g._fresh_run()
		g._begin_round()
	if frame == 200:
		_shot("user://shot_table.png")
		print("sounds loaded: ", main.sounds.size(), " of ", main.SOUNDS.size())
		print("music playing: ", main.music_director._song)
		main.host.best["shot_check"] = 1
		main.save_game()
		print("save written: ", FileAccess.file_exists("user://glimmerjack.cfg"))
		main.host.best.erase("shot_check")
		main.save_game()
		return true
	return false


func _shot(path: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))
