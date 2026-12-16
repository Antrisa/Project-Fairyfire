extends "res://tools/dev/balance_check.gd"
# In-memory regression checks. Run with --headless --script res://tools/dev/hunt_route_check.gd.

func _stage(n: int, lead: int) -> void:
	_table()
	g.oath = 1
	g.round_no = n
	g.rounds_done = n - 1
	g.boss = "mid" if n in [3, 6] else ("final" if n == 8 else "")
	g.ride_left = lead
	g.ride_from = lead
	g.game_no = 1
	g.gold = 400
	g.dealer_stack = 500


func _test_prices() -> void:
	_table()
	for row in [[1, 6, 10], [4, 9, 15], [7, 12, 19], [10, 15, 24]]:
		g.round_no = row[0]
		_check(g._market_price(6) == row[1] and g._market_price(10) == row[2], "Linear market %d" % row[0])
		_check(g._sell_price("magpie") == row[1] / 2, "Current half, round down")
		_check(g._reroll_price() == 2 + row[0], "Rerolls unchanged")
	g.round_no = 4
	g.oath = 3
	_check(g._patron_price("magpie") == 5 and g._sell_price("magpie") == 2, "Rental and resale")
	g.patrons = ["wyrm"]
	_check(g._patron_price("magpie") == 4 and g._sell_price("magpie") == 0, "Wyrm discount and restriction")
	g.lep_pot = 27
	_check(g._sell_price("leprechaun") == 27, "Leprechaun keeps its pot")
	g.patrons = []
	for mode in [0, 1, 3]:
		g.oath = mode
		for table in [1, 4, 7, 10]:
			g.round_no = table
			g._stock()
			for item in g.shop_items:
				var base: int
				match item.kind:
					"pack": base = Game.PACKS[item.id][2]
					"patron": base = Game.PATRONS[item.id][2]
					"wager": base = Game.WAGERS[item.id][3]
				var expected := ceili(base * (100 + 15 * (table - 1)) / 100.0)
				if mode == 3 and (item.kind == "patron" or (item.kind == "pack" and not item.id.ends_with("charm"))):
					expected = ceili(expected / 2.0)
				_check(item.price == expected, "Actual stock %d %s" % [table, item.id])


func _test_clock() -> void:
	_stage(3, -1)
	g.dealer_stack = 0
	g._enter_shop()
	_check(g.ride_left == 24 and g.phase == "shop", "Starts after clearing first miniboss")
	for n in [1, 2, 3, 4, 5, 6, 7, 8]:
		_stage(n, 12)
		var chasing: bool = n in [4,5,7]
		for d in [9, 10, 11, 20]:
			g.game_no = d
			var expected: int = 0 if d < 10 else int(g._bets()[0]) * (1 if chasing else d - 9)
			_check(g._hunt_drain() == expected, "Drain table %d deal %d" % [n,d])
		g._ride_deal()
		g._ride_deal()
		_check(g.ride_left == (11 if chasing else 12), "No double tick %d" % n)
		g.game_no = 35
		_check(not g._ride_finish(), "No early gate")
		g.game_no = 36
		_check(g._ride_finish() == (not chasing), "Gate on unchased tables only")
		if not chasing: _check(g.over_why == Game.GATE_SHUT, "Show gate reason")
	for ranks in [[10,10],[10,8],[9,9],[8,8]]:
		_stage(4, 7)
		_split(ranks[0], ranks[1])
		_check(g.ride_left == 6, "Split costs one, including ties")
		g._ride_deal()
		_check(g.ride_left == 6, "Duplicate callback ignored")
	_stage(6,2)
	g.dealer_stack = 0
	g._ride_deal()
	g._ride_deal()
	_check(g.ride_left == 6, "Four deals earned exactly once for boss six")
	for n in [4,5,7]:
		_stage(n,1)
		g._finish()
		g._tally_skip()
		g._after_game()
		_check(g.phase == "over" and g.over_why == Game.RIDE_FELL, "Caught with money left")
		_stage(n,1)
		g.dealer_stack = 1
		g._finish()
		g._tally_skip()
		_check(g.dealer_stack == 0 and g.ride_left == 4 and not g._ride_finish(), "A last-deal clear counts")
	for mode in [0,1]:
		_stage(4,1)
		g.oath = mode
		g.house_broken = mode == 1
		g.game_no = 45
		g._ride_deal()
		_check(g._hunt_drain() == 0 and g.ride_left == 1 and not g._ride_finish(), "Classic and Free Play excluded")


func _test_trail() -> void:
	for n in [3,6]:
		_stage(n,-1)
		g.dealer_stack = 0
		g.phase = "result"
		g._continue_result()
		_check(g.phase == "sweep", "Miniboss pack")
		_check(g._rider_lesson() == (n == 3), "Only the first mini-boss teaches the chase")
		_check(n != 3 or g.ride_left == 24 and g.waymarks.chase_shown(g), "Road and lead visible while learning")
		if n == 3:
			for page in Game.RIDER_STORY.size(): g.press("hunt_story")
		g.press("sweep/0")
		_check(g.pack_choices.count("charm/false_trail") == (1 if n == 3 else 0), "First miniboss pack only")
		if n == 3:
			g._pack_pick(0)
			_check(g.phase == "shop" and g.ride_left == 24 and g.held.size() == 1 and g.held[0].id == "false_trail", "Choose and carry the charm")
			g._held_press(0)
			_check(g.held.size() == 1 and g.ride_left == 24, "No shop use")
			g.patrons = ["fetch"]
			g._leave_shop()
			_check(g.held.size() == 1, "No Fetch clone")
		_check("false_trail" not in g._open_charms(), "Never roll in shop packs or ordinary rewards")
	for n in [4,5,6,7,8]:
		_stage(n,7)
		g.held = [{"id":"false_trail","dark":false}]
		g._held_press(0)
		_check(g.held.size() == 1, "Cannot use above six")
		g.ride_left = 6
		g._held_press(0)
		if n in [6,8]:
			_check(g.ride_left == 6 and g.held.size() == 1, "No frozen use")
		else:
			_check(g.ride_left == 14 and g.held.is_empty() and g.trail_spent, "One tile gained")
			g.held = [{"id":"false_trail","dark":true}]
			g.ride_left = 1
			g._held_press(0)
			_check(g.ride_left == 1, "Duplicate cannot be spent")
	_stage(7,1)
	g.held = [{"id":"false_trail","dark":false}]
	g.dealer_stack = 0
	g._enter_shop()
	_check(g.held.is_empty(), "Unused charm frees slot before the final fight")


func _initialize() -> void:
	seed(240612)
	host = Host.new()
	host.touch = true
	_test_prices()
	_test_clock()
	_stage(3, -1)
	host.best[Game.RIDER_KEY] = 1
	g.phase = "result"
	g.dealer_stack = 0
	g._continue_result()
	_check(not g._rider_lesson() and g.phase == "sweep", "No repeated lesson after completing it")
	for carry in [true, false]:
		_stage(4, 7)
		g.held = [{"id":"false_trail","dark":false}] if carry else []
		g._ride_deal()
		var before: int = g.rng.state
		g._to_bet()
		_check(g.said_t > 0 and g.ride_left == 6 and before == g.rng.state, "Warning with no change to deal or lead")
		if carry:
			g._held_press(0)
			_check(g.said_t == 0 and g.ride_left == 14, "Using False Trail clears the warning")
	_test_trail()
	g = null
	host.free()
	print("Hunt route checks: ", "FAIL" if failed else "PASS", " (", checks, ")")
	quit(1 if failed else 0)
