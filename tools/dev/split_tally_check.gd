extends "res://tools/dev/balance_check.gd"
# Exercise the real payout queue on a temporary host with no save file.
var cases := 0


func _display(expected: int, mode: int, label: String) -> void:
	var wallet: int = g.gold
	var dealer: int = g.dealer_stack
	var mvp: Dictionary = g.mvp_gold.duplicate()
	if mode == 0:
		g._tally_tick(90.0)
	elif mode == 1:
		g._tally_skip()
	else:
		while g.tally.size() > 1:
			g._tally_tick(g.tally_t + 0.00001)
		g._tally_skip()
	_check(not g.holding and g.tally.is_empty(), label + " queue drained")
	_check(g.tally_sum == expected, label + " expected %d got %d" % [expected, g.tally_sum])
	_check(g.gold == wallet and g.dealer_stack == dealer and g.mvp_gold == mvp, label + " animation changed settlement")
	if expected > 0:
		_check(g.hand_fx == "win", label + " win stamp")
		if mode:
			_check(g._pay_shown() == expected, label + " skip must finish immediately")
		else:
			g._pay_shown()
			g.clock += 2.1
			_check(g._pay_shown() == expected, label + " final badge")


func _outcomes() -> void:
	# 18, 19 or 20 against a dealer's 19. Every ordering of two to four
	# hands, with level stakes and alternating doubles. Exercise every skip.
	for count in range(2, Game.MAX_SPLITS + 2):
		for pattern in int(pow(3, count)):
			for doubles in 2:
				for mode in 3:
					_table()
					g.phase = "dealer"
					var flags := pattern
					var expected := 0
					var gains: Array = []
					for pos in count:
						var net := flags % 3 - 1
						flags = floori(flags / 3.0)
						var doubled: bool = doubles == 1 and pos % 2 == 1
						var amount := 12 if doubled else 6
						var hand := [g._card(10, pos), g._card(9 + net, 3 - pos)]
						if pos == count - 1:
							g.mine = hand
							g.doubled = doubled
							g.stake = amount
						else:
							g.split_done.append({"cards":hand, "stake":amount, "doubled":doubled})
						expected += amount * net
						if net != 0:
							gains.append(expected)
					g._finish()
					var label := "%d hands, pattern %d, doubles %d, mode %d" % [count,pattern,doubles,mode]
					_check(g.gold == 100 + expected, label + " wallet")
					_check(g.best_win == maxi(0, expected), label + " best win")
					_check(g.games_played == 1 and g.games_won == int(expected > 0), label + " one deal")
					var subtotals: Array = []
					for step in g.tally:
						if step["do"] in ["pay", "drain"]:
							subtotals.append(int(step.get("sum", -9999)))
					_check(subtotals == gains, label + " running total")
					_display(expected, mode, label)
					cases += 1


func _specials() -> void:
	for mode in 3:
		_table(["moonhare"])
		_split(10,10)
		_check(g.gold == 115 and g.mvp_gold.get("moonhare",0) == 3, "Only the second six receives x1.5")
		_check(g.tally.filter(func(st):return st.has("sum")).map(func(st):return st.sum) == [6,6,12,15,15], "No reset or second multiplication of the first win")
		_display(15, mode, "Moon Hare")
		_table(["brownie"])
		_split(8,10)
		_check(g.gold == 106, "Rescued loss")
		_display(6, mode, "Rescued loss")
		_table()
		g.pursuit_unit = 2
		_split(10,10)
		_check(g.gold == 108 and g.dealer_stack == 80, "Pursuit damage excluded")
		_display(8, mode, "Pursuit")
		_table()
		g.mine = [g._card(10,0),g._card(10,1)]
		g.split_done = [{"cards":[g._card(10,2),g._card(8,3)], "doubled":false,"stake":6}]
		g.split_done[0].cards[0].silver = true
		g._finish()
		_check(g.gold == 103, "Silver refunds")
		_display(3, mode, "Silver refund")
		_table()
		g.mine = [g._card(10,2),g._card(10,2)]
		g.wager_on = "court"
		g.wager_paid = 3
		g._wager_deal()
		_check(g.wager_won_hand == 18 and g.gold == 118, "Court Match paid at deal")
		_split(10,10)
		_check(g.gold == 130 and g.wager_won_hand == 0, "Opening wager paid once")
		_display(30, mode, "Opening wager")
		_table()
		g.theirs = [g._card(10,0),g._card(10,1),g._card(5,2)]
		g.wager_on = "bust"
		g.wager_paid = 3
		_split(10,10)
		_check(g.gold == 121 and g.wager_paid == 0, "End wager paid once")
		_display(21, mode, "End wager")
		_table()
		g._finish()
		_display(6, mode, "Single hand")
		_table()
		g.mine = [g._card(1,1),g._card(10,2)]
		g._settle("win", "Twenty-one!", true)
		_display(9, mode, "Natural")


func _play() -> void:
	_table()
	g.pile.clear()
	for i in 6:
		g.pile.append(g._card(10, i % 4))
	for i in 3:
		_check(g._can_split(), "Re-split %d" % i)
		g.press("split")
	_check(g.split_wait.size() == 3 and not g._can_split(), "Cap of four hands")
	for i in 4:
		g.press("stand")
	_check(g.phase == "dealer" and g.split_done.size() == 3, "Four hands played")
	g._finish()
	_check(g.gold == 124 and g.best_win == 24, "Four live wins")
	_display(24, 0, "Four live wins")
	g._to_bet()
	g.phase = "turn"
	g.mine = [g._card(10,1),g._card(10,2)]
	g.theirs = [g._card(10,2),g._card(9,3)]
	g.stake = 3
	g._finish()
	_check(g.gold == 127 and g.best_win == 24, "New deal resets the count")
	_display(3, 1, "Following deal")


func _initialize() -> void:
	seed(1391)
	host = Host.new()
	_outcomes()
	_specials()
	_play()
	g = null
	host.free()
	print("Split counter ", "FAIL" if failed else "PASS", " | ",cases," combinations | ",checks," checks")
	quit(1 if failed else 0)
