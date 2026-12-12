extends SceneTree
# Screenshots of the standalone menus (tools/dev): the title menu, Settings, Credits and its licence page, a hand,
# the pause menu and its quit box, then Save and leave and the title's Continue. Saves user://menu_*.png. Run like
# glimmer_shot.gd (under xvfb-run, with --audio-driver Dummy and a timeout).

var main
var frame := 0
var step := 0
var g


func _initialize() -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)


func _process(_delta: float) -> bool:
	frame += 1
	if frame % 25 != 0:
		return false
	g = main.host.game
	var m = main.menu
	match step:
		0: g._title_go()                                  # the first click: the settled title
		1: _shot("menu_title")
		2: m.press("settings")
		3:
			main.host.hover = "vol/music/6"
			_shot("menu_settings")
			m.close()
		4: m.press("credits")
		5: _shot("menu_credits")
		6: m.press("credits_next")
		7:
			_shot("menu_licences")
			m.close()
		8: m.press("new")
		9:
			g._deck_go()
		10: _shot("menu_hand")
		11: print("pause opened: ", m.cancel())
		12: _shot("menu_pause")
		13: m.press("quit_run")
		14:
			_shot("menu_confirm")
			m.close()
		15: m.press("leave")                              # save and leave: back to the title, run kept
		16:
			print("saved run held: ", main.saved_run != null, "  ", main.saved_run_line())
			print("back on the title, intro skipped: ", float(main.host.game.opening.time) >= 20.75)
		17: _shot("menu_continue")
		18: m.press("continue")
		19:
			print("continued to phase: ", main.host.game.phase, "  gold ", main.host.game.gold)
			_shot("menu_resumed")
			return true
	step += 1
	return false


func _shot(name: String) -> void:
	root.get_viewport().get_texture().get_image().save_png("user://%s.png" % name)
	print("shot ", name)
