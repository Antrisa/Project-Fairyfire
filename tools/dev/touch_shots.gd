extends SceneTree
# Checks the touch rules (scripts/host.gd, 13 Dec) with fake fingers: a tap-then-confirm buy in the market, a hold that
# reads without buying, the MENU button and Android's back gesture. Saves user://touch_*.png. Run like glimmer_shot.gd
# (under xvfb-run at 1280x720, with --audio-driver Dummy and a timeout).

var main
var host
var g
var frame := 0
var step := 0
var buy_id := ""
var gold0 := 0


func _initialize() -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)


func _finger(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.device = InputEvent.DEVICE_ID_EMULATION
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at * 2.0                 # the 640 x 360 table shown 2x in the 1280 x 720 window
	e.global_position = e.position
	Input.parse_input_event(e)


func _centre(id: String) -> Vector2:
	for h in host.hits:
		if str(h[0]) == id:
			return (h[1] as Rect2).get_center()
	return Vector2(-1, -1)


func _first(prefix: String) -> String:
	for h in host.hits:
		if str(h[0]).begins_with(prefix) and bool(h[2]):
			return str(h[0])
	return ""


var up_at := Vector2(-1, -1)          # a quick tap lifts on the next-but-one frame (a hold is 0.35 s)


func _tap(at: Vector2) -> void:
	_finger(at, true)
	up_at = at


func _process(_delta: float) -> bool:
	frame += 1
	if up_at.x >= 0.0 and frame % 20 == 3:
		_finger(up_at, false)
		up_at = Vector2(-1, -1)
	if frame % 20 != 0:
		return false
	host = main.host
	g = host.game
	if g == null:
		return false
	match step:
		0: g._title_go()
		1: main.menu.press("new")
		2:
			main.menu.stack.clear()
			g._deck_go()
		3:
			_shot("touch_table")
			host.touch = true
			g.gold = 999
			g.phase = "shop"
			g._stock()
		4:
			buy_id = _first("buy/")
			gold0 = g.gold
			print("buying ", buy_id)
			_tap(_centre(buy_id))
		5: pass
		6:
			print("one tap: armed=", host.touch_armed, " hover=", host.hover, " gold same=", g.gold == gold0)
			_shot("touch_buy_picked")
			_tap(_centre(buy_id))
		7: pass
		8:
			print("second tap: bought=", g.gold < gold0, " armed='", host.touch_armed, "'")
			buy_id = _first("buy/")
			gold0 = g.gold
			_finger(_centre(buy_id), true)          # hold
		9: pass
		10:
			print("held: reading=", host.touch_reading, " hover=", host.hover)
			_shot("touch_hold_read")
			_finger(_centre(buy_id), false)
		11:
			print("after hold: nothing bought=", g.gold == gold0, " hover='", host.hover, "'")
			gold0 = g.gold
			var r: Rect2
			for h in host.hits:
				if str(h[0]) == "reroll":
					r = h[1]
			_tap(Vector2(r.get_center().x, r.end.y + 9))   # a near miss, 9 px under the button
		12:
			print("near miss under Reroll rerolled: ", g.gold < gold0)
			g._leave_shop()
		13:
			print("phase now ", g.phase, "  MENU button drawn: ", _centre("touch_pause") != Vector2(-1, -1))
			_tap(_centre("touch_pause"))
		14: pass
		15:
			print("MENU tap opened: ", main.menu.top(), " game phase ", host.game.phase if host.game else "none", " busy ", g._af_busy())
			_shot("touch_pause")
			main.menu.close()
		16:
			main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		17:
			print("back gesture opened: ", main.menu.top())
			return true
	step += 1
	return false


func _shot(name: String) -> void:
	root.get_viewport().get_texture().get_image().save_png("user://%s.png" % name)
