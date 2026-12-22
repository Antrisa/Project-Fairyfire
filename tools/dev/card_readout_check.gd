extends "res://tools/dev/balance_check.gd"
# Run headless. The projected score must match a real cast without spending
# a charge, consuming RNG, revealing hidden information or moving a card.
const Display := preload("res://scripts/card_readout.gd")
var samples := 0


func _ready_hand(team: Array = []) -> void:
	_table(team)
	g.spells = ["swap"]
	g.charges = {"swap": 2}
	g.hidden = true
	g.mine = [g._card(10, 0), g._card(6, 2)]
	g.theirs = [g._card(11, 3), g._card(9, 1)]
	host.hover = "cast/swap"
	host.touch_armed = ""


func _gates() -> void:
	_ready_hand()
	_check(Display.showing_switch(g), "hover or controller focus")
	host.hover = ""
	_check(not Display.showing_switch(g), "no preview at rest")
	host.touch_armed = "cast/swap"
	_check(Display.showing_switch(g), "touch choice")
	for state in ["bet","shop","pack","result","dealer","over"]:
		g.phase = state
		_check(not Display.showing_switch(g), "stale focus in " + state)
	g.phase = "turn"
	for block in [{"deck_view":true}, {"dice_wait":[{}]}, {"spun":"swap"}, {"tied":"swap"},
			{"theirs":[]}, {"mine":[]}, {"spells":[]}, {"charges":{"swap":0}}]:
		var key: String = block.keys()[0]
		var old = g.get(key)
		g.set(key, block[key])
		_check(not Display.showing_switch(g), "blocked by " + key)
		g.set(key, old)
	host.dragging = true
	_check(not Display.showing_switch(g), "no preview on drag")
	host.dragging = false
	g.dealer = "winter_king"
	g.actions = 0
	_check(not Display.showing_switch(g), "no actions left")
	_check(Display.projected(g, {}, true) == "?", "hidden card must never be read")
	for scenario in ["wisp", "brollachan", "shade"]:
		_ready_hand()
		match scenario:
			"wisp": g.patrons = ["wisp"]
			"brollachan": g.dealer = "brollachan"
			"shade": g.theirs[0].hk = "shade"
		for rank in range(1,14):
			g.theirs[0].rank = rank
			_check(g._face_down(0) and Display.projected(g, g.theirs[0], g._face_down(0)) == "?", "concealed " + scenario)
	_ready_hand()
	g.theirs[0].rank = 13
	g.mine = [g._card(1,1), g._card(9,2), g._card(6,3)]
	_check(Display.projected(g, g.theirs[0], false) == "20", "soft ace becomes one")
	g.mine[0].star = true
	_check(Display.projected(g, g.theirs[0], false) == "21", "wild adjusts")
	g.patrons = ["moth"]
	_check(Display.projected(g, g.theirs[0], false) == "22", "Moth limit")
	g.patrons = ["kelpie"]
	_check(Display.projected(g, g.theirs[0], false) == "23", "Kelpie limit")


func _compare(incoming: Dictionary, pick := -1) -> void:
	var snap: Array = [g.mine, g.theirs, g.glam_extra, g.split_wait, g.split_done, g.charges, g.gold, g.rng.state, g.actions]
	var old := snap.duplicate(true)
	var forecast := Display.projected(g, incoming, false)
	_check(old == [g.mine, g.theirs, g.glam_extra, g.split_wait, g.split_done, g.charges, g.gold, g.rng.state, g.actions], "mutated hand")
	var charge: int = g.charges.swap
	var sent: int = g.mine.back().id
	g._cast("swap")
	if pick >= 0:
		_check(g.switch_pick and g.charges.swap == charge, "wait for choice")
		host.hover = "glam/%d" % pick
		_check(Display.showing_switch(g), "keep both options while choosing")
		g.press(host.hover)
	_check(g.charges.swap == charge - 1 and not g.switch_pick, "one cast")
	_check(g.mine.back().id == incoming.id and (g.glam_extra[0] if pick == 1 else g.theirs[0]).id == sent, "wrong targets")
	_check(forecast == str(g._my_total()), "forecast changed at cast")
	samples += 1


func _hands() -> void:
	for team in [[], ["moth"], ["kelpie"], ["banshee"], ["echo","moth","kelpie"]]:
		_ready_hand(team)
		for rank in range(1,14):
			for neg in [false, true]:
				for kind in ["plain", "wild", "mirror", "frost", "die", "choice", "long", "split"]:
					g.charges.swap = 2
					g.mine = [g._card(1,2), g._card(4,1), g._card(8,2)]
					g.theirs = [g._card(rank, rank%4, neg), g._card(10,1)]
					g.split_done.clear()
					g.split_wait.clear()
					g.fx.clear()
					match kind:
						"wild": g.mine[0].star = true
						"mirror","frost": g.theirs[0].hk = kind
						"die":
							g.mine[1].die = true
							g.mine[1].pick = 7
						"choice":
							g.mine[0].opts = [3,5,7]
							g.mine[0].pick = 5
						"long":
							g.mine.append_array([g._card(11,1,true), g._card(10,2), g._card(7,0), g._card(9,3)])
						"split":
							g.split_done = [{"cards":[g._card(1,0),g._card(4,2)]}]
							g.split_wait = [[g._card(1,3)]]
					_compare(g.theirs[0])
	for reverse in [true,false]:
		for pick in [0,1]:
			_ready_hand()
			g.dealer = "glamourer"
			g.glam_extra = [g._card(5,1)]
			if reverse:
				g.glam_extra[0].id = -2
			_compare(g.theirs[0] if pick == 0 else g.glam_extra[0], pick)


func _initialize() -> void:
	host = Host.new()
	host.touch = false
	_gates()
	_hands()
	g = null
	host.free()
	print("Switch previews verified against ", samples, " casts. Checks ", checks, ". ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
