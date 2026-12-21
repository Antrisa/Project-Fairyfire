extends SceneTree
# godot --headless --audio-driver Dummy --script res://tools/dev/balance_check.gd
# Exercise actual deals, seats, rewards and checkpoints on a host with no save file.
const Host = preload("res://scripts/host.gd")
const Game = preload("res://scripts/arcade_cards.gd")
var host
var g
var failed := false
var checks := 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed = true
		push_error(what)


func _table(team: Array = []) -> void:
	host.best = {"cards_unlocked": Game.UNLOCKS.duplicate()}
	g = Game.new(host)
	g.rng.seed = 7524
	g._fresh_run()
	g.felt_at = Rect2(10, 29, 456, 319)
	g.phase = "turn"
	g.round_no = 3
	g.dealer = "sorrel"
	g.borrowed = []
	g.oath = 0
	g.stake = 6
	g.gold = 100
	g.dealer_stack = 100
	g.queen_full = 100
	g.mine = [g._sample(10, 1), g._sample(10, 2)]
	g.theirs = [g._sample(10, 0), g._sample(9, 2)]
	g.patrons = team.duplicate()


func _wagers() -> void:
	var teams := [[], ["hobgoblin"], ["echo", "hobgoblin"]]
	for i in teams.size():
		_table(teams[i])
		g.phase = "bet"
		g.wagers = ["court"]
		g.wager_on = "court"
		g._bet(1)
		var fee := 3 * (1 << i)
		_check(g.wager_paid == fee and g.stake == 6, "Court Match fee %d" % fee)
		g.mine = [g._sample(5, 2), g._sample(3, 2)]
		g._wager_deal()
		_check(g.gold == 100 - fee + 6 * fee, "Court Match gross %d" % (6 * fee))
		_check(g._wager_deal() == "", "Pay the wager once")
	_table(["hobgoblin"])
	g.wager_on = "bust"
	g.wager_paid = g._wager_cost()
	g.hag_took = "hobgoblin"
	g._wager_settle(true, 0)
	_check(g.gold == 118, "The 150% tier uses the fee already paid, even after the Hag acts")
	_table(["crow", "hobgoblin"])
	g.wager_on = "court"
	g.wager_paid = g._wager_cost()
	g._wager_settle(false)
	_check(g.gold == 106 and g.crow_used, "The Crow refunds the full paid fee once")


func _split(first: int, second: int) -> void:
	g.phase = "dealer"
	g.mine = [g._sample(10, 3), g._sample(second, 2)]
	g.split_done = [{"cards": [g._sample(10, 1), g._sample(first, 0)], "stake": 6, "doubled": false}]
	g._finish()


func _splits() -> void:
	for previous in ["win", "push", "lose"]:
		for ranks in [[9, 9], [9, 8], [10, 10], [8, 10], [8, 8]]:
			_table()
			g.wager_on = "even"
			g.wager_paid = 3
			g.last_how = previous
			_split(ranks[0], ranks[1])
			var net: int = (ranks[0] + ranks[1] - 18) * 6
			var push: bool = ranks == [9, 9]
			_check(g.gold == 100 + net + (48 if push else 0), "Even Odds after %s, ranks %s" % [previous, ranks])
			_check((g.last_how == "push") == push, "Every split hand must push")
	_table(["clurichaun"])
	_split(9, 9)
	_check(g.gold == 88 and g.last_how == "lose", "Clurichaun loses both split ties")
	_table(["clurichaun", "bogle"])
	g.mine.append(g._sample(2, 0))
	g._finish()
	_check(g.last_how == "push", "A Bogle rescue is not a tie")


func _copies() -> void:
	var expected := {"wisp": 12, "dragonfly": 18, "thorn": 12, "redcap": 9}
	for id in expected:
		for held_at in 2:
			_table([id])
			g.phase = "shop"
			g.rounds_done = 1
			g._seat_patron("pool")
			g.rounds_done = 2
			g.sell_what = "seat/1"
			g._sell()
			_check(g.patrons == [id, id], "Reflecting Pool copies " + id)
			g.phase = "turn"
			g.dealer = "coin_hag"
			g.hag_took = id
			g.hag_seat = held_at
			g.gold = 100
			g.doubled = id == "redcap"
			g.mine[1] = g._sample(1, 0)
			g._finish()
			_check(g._n(id) == 1 and g._seats_for(id) == [1 - held_at], "One free copy of " + id)
			_check(g.gold == 100 + expected[id] and g.dealer_stack == 100 - expected[id], "Hag vs " + id)
	_table(["wisp", "cat", "wisp"])
	g.hag_took = "wisp"
	g.hag_seat = 0
	g.seat_xs = [0, 50, 100]
	g.seat_row = Rect2(0, 0, 150, 60)
	g._reorder(0, Vector2(120, 15))
	_check(g.hag_seat == 2 and g._seats_for("wisp") == [1], "The Hag follows the physical seat on drag")
	g._remove_patron_at(0)
	_check(g.hag_seat == 1 and g._seats_for("wisp") == [0], "Removing an earlier seat shifts the held seat")
	g._remove_patron_at(1)
	_check(g.hag_took == "" and g._n("wisp") == 1, "Removing a held seat releases only that seat")
	_table(["echo", "cat"])
	_check(Game.ECHO_OK.has("cat") and g._n("cat") == 2, "Cat Sith and Echo Bell are compatible")
	var successes := 0
	for k in 10000:
		successes += int(g._cat_tie())
	_check(abs(successes - 7500) < 200, "One Echo gives the Cat a 75% chance on ties")


func _patrons() -> void:
	for id in ["wisp", "thorn", "clurichaun"]:
		_table(["echo", id])
		g._pay("win", "", false, false)
		_check(g.gold == 118, id + " and Echo Bell pay x3")
	_table(["echo", "thorn"])
	g._pay("lose", "", false, true)
	_check(g.gold == 82, "A Thorn bust mirrors its x3 win")
	for amount in [1, 3, 10, 11]:
		_table(["mouse"])
		g.stake = amount
		g._pay("lose", "", false, false)
		_check(100 - g.gold == {1: 1, 3: 2, 10: 9, 11: 9}[amount], "Mouse discount for %d" % amount)
	_table(["ghillie", "toad"])
	g.mine = [g._sample(2, 0), g._sample(3, 1), g._sample(4, 2), g._sample(5, 3)]
	g._finish()
	_check(g.gold == 109 and g.last_how == "win", "Four light cards count as 20 and add one low bet")
	g.mine[0].neg = true
	_check(g._light_cards() == 3 and g._outcome()[0] == "lose", "A shadow cannot complete the four")
	_table(["banshee", "magpie"])
	g.mine.append(g._sample(2, 2, true))
	g._pay("win", "", false, false)
	_check(g.gold == 112, "Banshee doubles the Magpie's shadow bonus")
	_table(["fox", "owl"])
	g.mine = [g._sample(10, 2), g._sample(10, 3)]
	g._pay("win", "", false, false)
	_check(g.gold == 109 and g.dealer_stack == 94, "Two matching seasons give one extra low bet")
	g.mine[0].suit = 3
	_check(g._season_bonus() == 0, "The same season counts only once")
	g.mine[0].star = true
	g.mine[0].suit = 2
	_check(g._season_bonus() == 0, "Stars have no matching season")
	for rank in [7, 12]:
		var id := "salamander" if rank == 7 else "gancanagh"
		for n in range(1, 4 if rank == 7 else 3):
			_table([id])
			g.mine = [g._sample(rank, 0), g._sample(rank if n > 1 else 8, 1)]
			if n == 3:
				g.mine.append(g._sample(7, 2))
			g._pay("win", "", false, false)
			_check(g.gold == 100 + [0, 12, 18, 30][n], "%s with %d matching cards" % [id, n])
		_table()
		g.deck = [g._sample(5, 0)]
		_check(not g._unowned().has(id), "Omit " + id + " when no matching card exists")
		g.deck.append(g._sample(rank, 0))
		_check(g._unowned().has(id), "Offer " + id + " once its rank exists")


func _final() -> void:
	_table()
	g.dealer = "queen"
	g.round_no = 11
	g.rounds_done = 10
	g.first_guard = true


func _queen_deals() -> void:
	for form in [0, Game.SHADOW_AT]:
		for style in ["normal", "double", "21", "natural", "minus", "split", "split_double", "small_first"]:
			_final()
			g.queen_phase = form
			g.stake = 160
			g.dealer_stack = 101
			g.queen_full = 101
			g.doubled = style == "double"
			var payout := 160
			if style in ["21", "natural"]:
				g.mine[1] = g._sample(1, 2)
			if style == "minus":
				g.mine = [g._sample(7, 1, true), g._sample(7, 2, true), g._sample(7, 3, true)]
				payout = 480
			if style in ["split", "split_double", "small_first"]:
				var first := 10 if style == "small_first" else 70
				g.split_done = [{"cards": [g._sample(10, 1), g._sample(10, 0)], "stake": first, "doubled": style == "split_double"}]
				payout += first
			if style == "natural":
				g._settle("win", "Twenty-one on the deal!", true)
				payout = 240
			else:
				g._finish()
			var where := "form %d, %s" % [form, style]
			_check(g.dealer_stack == 51 and not g.shed_due and g.guard_blocked, "One half per deal, round in her favour " + where)
			_check(g.gold == 100 + payout and not g.first_guard, "Full payout " + where)
			g._take_from_dealer(100, false)
			_check(g.dealer_stack == 0, "Only the first winning deal is guarded " + where)
	_final()
	g._settle("push", "")
	_check(g.first_guard and g.dealer_stack == 100, "A push keeps the guard")
	_final()
	g._settle("lose", "")
	_check(g.first_guard and g.dealer_stack == 106, "A loss keeps the guard and grows the purse")
	g.stake = 160
	g._finish()
	_check(g.dealer_stack == 53, "The guard still works after a paid loss")
	_final()
	g._finish()
	_check(not g.first_guard and g.dealer_stack == 94 and not g.guard_blocked, "A small win uses the guard once")
	for cash in [30, 1650, 2500, 3300, 25000]:
		_final()
		g.gold = cash
		g._begin_round()
		var expected := 330 if cash <= 1650 else (500 if cash == 2500 else 660)
		_check(g.queen_full == expected and g.dealer_stack == expected, "Arrival gold %d" % cash)
		g.gold = 25000
		host.best["glimmerjack_market"] = g._snapshot("bet")
		g = Game.new(host)
		_check(g.first_guard and g.dealer_stack == expected and g.queen_bonus == expected - 330, "Resume keeps her purse and bonus")
		g.queen_games = 2
		g._queen_shed()
		_check(g.first_guard and g.queen_full == expected + 60, "Shadow keeps the original bonus and rising stakes")
	_final()
	var old: Dictionary = g._snapshot("bet")
	old.erase("queen_bonus")
	host.best["glimmerjack_market"] = old
	g = Game.new(host)
	_check(g.first_guard and g.dealer_stack == 100 and g.queen_bonus == 0, "Continue an older fight without changing the purse")


func _bosses() -> void:
	_final()
	g.stake = 90
	g._finish()
	_check(g.gold == 190 and g.dealer_stack == 50 and g.guard_blocked, "Guard limits damage, not winnings")
	g._take_from_dealer(60, false)
	_check(g.dealer_stack == 0, "Only the first win is guarded")
	for bypass in ["double", "21", "minus"]:
		_final()
		g.dealer = "morrigan"
		g.boss = "final"
		g.oath = 1
		g.stake = 90
		g.doubled = bypass == "double"
		if bypass == "21":
			g.mine[1] = g._sample(1, 2)
		g._take_from_dealer(90, bypass == "minus")
		_check(not g.first_guard and not g.guard_blocked and g.dealer_stack == 10, "Bypass with " + bypass)
	_final()
	g.warded = true
	g._settle("lose", "")
	_check(g.crown_losses == 0 and g.first_guard, "No gold lost behind a Ward")
	_final()
	g.patrons = ["brownie"]
	g._settle("lose", "")
	_check(g.crown_losses == 0, "A Brownie save keeps the crown")
	_final()
	_split(8, 8)
	_check(g.crown_losses == 1, "A split costs at most one crown loss")
	_final()
	_split(8, 10)
	_check(g.crown_losses == 0, "A break-even split preserves the crown")
	_final()
	g.wager_on = "long"
	g.wager_paid = 11
	g.mine = [g._sample(3, 1), g._sample(3, 2), g._sample(3, 3), g._sample(3, 0), g._sample(2, 0)]
	g._finish()
	_check(g.gold > 100 and g.crown_losses == 1, "A side wager cannot erase a main loss")
	g.first_guard = false
	g._queen_shed()
	_check(g.first_guard and g.crown_losses == 1, "A new Queen form renews the guard, not the crown allowance")
	for losses in [0, 2, 3]:
		_final()
		g.crown_losses = losses
		g._record_queen_win()
		_check(g._wins() == 1 and g._stats().get("crowns", 0) == int(losses < 3), "Queen victory with %d paid losses" % losses)


func _checkpoints() -> void:
	_final()
	g.game_no = 4
	g.queen_games = 3
	g.crown_losses = 2
	g.first_guard = false
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "best", {"glimmerjack_market": g._snapshot("bet")})
	var copy := ConfigFile.new()
	_check(copy.parse(cfg.encode_to_text()) == OK, "Save file round trip")
	var saved: Dictionary = copy.get_value("progress", "best").glimmerjack_market
	host.best["glimmerjack_market"] = saved
	g = Game.new(host)
	_check(g.phase == "bet" and not g.first_guard and g.crown_losses == 2, "Continue the same crown challenge")
	saved.erase("first_guard")
	saved.erase("crown_losses")
	g = Game.new(host)
	_check(g.phase == "bet" and not g.first_guard and g.crown_losses == 3, "An older ongoing fight remains winnable")
	saved.game_no = 1
	saved.queen_games = 0
	g = Game.new(host)
	_check(g.phase == "bet" and g.first_guard and g.crown_losses == 0, "Old save at the first deal qualifies")
	host.best["glimmerjack_market"] = g._snapshot("shop")
	g = Game.new(host)
	_check(g.phase == "shop" and g.gold == 100, "Market checkpoint still loads")


func _moon_hare() -> void:
	var folder := "res://art/arcade/"
	for item in [["patrons/moonhare_idle", 420, 26], ["patrons/moonhare_idle_big", 840, 52], ["seasonal/moonhare", 576, 48]]:
		var tex: Texture2D = load(folder + item[0] + ".png")
		_check(tex != null and tex.get_size() == Vector2(item[1], item[2]), "Moon Hare strip " + item[0])
	_table(["moonhare"])
	g._pay("win", "", false, false)
	_check(g.gold == 106 and g.moon_run == 1 and not g.tally.any(func(step): return step.has("moon_bound")), "First win starts the streak")
	g._pay("push", "", false, false)
	_check(g.moon_run == 1, "Push holds the streak")
	g._pay("win", "", false, false)
	_check(g.gold == 115 and g.moon_run == 2, "Second win pays x1.5")
	g._pay("lose", "", false, false)
	_check(g.moon_run == 0, "Loss clears Moon Hare")
	# Two Spring cards, a prior win and Pursuit at a three-gold table.
	_table(["moonhare", "hare"])
	g.oath = 1
	g.round_no = 2
	g.gold = 39
	g.stake = 9
	g.pursuit_unit = 3
	g.moon_run = 1
	g.dealer_stack = 33
	g.mine = [g._sample(8, 0), g._sample(6, 1), g._sample(7, 0)]
	g.theirs = [g._sample(3, 2), g._sample(10, 3), g._sample(7, 1)]
	g._finish()
	_check(g.gold == 63 and g.dealer_stack == 0, "Two hares take 33 and pay 24 on Pursuit")
	g._tally_tick(2.0)
	for id in ["hare", "moonhare"]:
		_check(g.fx.any(func(effect): return effect.get("id", "") == id), "Both hares animate " + id)
	var start := Vector2(290, 310)
	var hand := Vector2(238, 238)
	var before: int = g.rng.state
	var point: Vector2 = g._moon_bound(start, hand, 0.5)[0]
	_check(point.y < hand.y - 100 and absf(point.x - hand.x) < 10, "Clear the cards and payout")
	_check(g.rng.state == before, "Motion leaves the next deal alone")


func _late_hunt() -> void:
	for deal in [9, 10, 20]:
		for mode in [0, 1, 2]:
			_table()
			g.oath = 1 if mode > 0 else 0
			g.house_broken = mode == 2
			if mode == 2:
				g.fp_depth = 1
				g.fp_unit = 3
			g.game_no = deal
			var extra: int = g._bets()[0] * (deal - 9) if mode == 1 and deal >= 10 else 0
			if mode == 2 and deal >= 10:
				extra = 3 * (deal - 9)
			g._finish()
			_check(g.gold == 106 and g.dealer_stack == maxi(0, 94 - extra), "Late drain in Hunt and Free Play leaves Classic unchanged")
	for ranks in [[10, 10], [10, 8], [9, 9], [8, 8]]:
		_table()
		g.oath = 1
		g.game_no = 10
		g.dealer_stack = 70
		_split(ranks[0], ranks[1])
		var net: int = (ranks[0] + ranks[1] - 18) * 6
		var extra: int = g._bets()[0] if net > 0 else 0
		_check(g.gold == 100 + net and g.dealer_stack == 70 - net - extra, "At most one drain per net win")
	_table()
	g.oath = 1
	g.game_no = 10
	g.dealer_stack = 7
	g._finish()
	g._tally_skip()
	_check(g.dealer_stack == 0 and g.gold == 106, "Drain stops at zero without paying extra")
	g._after_game()
	_check(g.phase == "farewell", "Drain can finish the table")
	g.clock = g.af_at + Game.AF_EXIT_SECONDS
	g.update(0.05)
	_check(g.phase == "reward", "Drain earns just the dealer prize")
	_table()
	g.oath = 1
	g.boss = "final"
	g.first_guard = true
	g.stake = 50
	g.game_no = 10
	g._finish()
	_check(g.dealer_stack == 50 and g.gold == 150, "No late drain through the guard")


func _exit_dealer() -> void:
	g.phase = "result"
	g.dealer_stack = 0
	g._after_game()
	_check(g.phase == "farewell", "Bankrupt dealers get a farewell before their prize")
	g.clock = g.af_at + Game.AF_EXIT_SECONDS
	g.update(0.05)


func _dealer_rewards() -> void:
	for mode in [0, 1]:
		for won in [true, false]:
			_table()
			g.oath = mode
			g.game_no = 10 if mode == 1 else 2
			g.phase = "result"
			g.won_last = won
			g._after_game()
			_check(g.phase == "bet" and g.gold == 100 and g.dealer_stack == 100, "No per-hand prize or extra purse damage")
			_check(g.game_no == (11 if mode == 1 else 3), "Move to the next deal")
	# A real win still pays the bet. A dealer who still has gold at the limit gives no prize.
	_table()
	g.game_no = Game.GAMES
	g._finish()
	g._tally_skip()
	_check(g.gold == 106 and g.dealer_stack == 94, "Winning hand still pays in full")
	g._after_game()
	_check(g.phase == "result" and g.outlast_said, "Survival line is shown once")
	g._after_game()
	_check(g.phase == "shop" and g.gold == 106, "Survive five games to shop, even after a win")
	# A fifth-game clear, including a split decided by the first hand.
	for pick in ["gold", "spell", "skip"]:
		_table()
		g.game_no = Game.GAMES
		g.won_last = pick != "skip"
		_exit_dealer()
		_check(g.phase == "reward" and g.offers.has("gold"), "One prize for the dealer")
		var choices: Array = g.offers.duplicate()
		g._continue_result()
		_check(g.phase == "reward" and choices == g.offers, "No second roll on repeated input")
		var gain: int = g._reward_gold() if pick == "gold" else 0
		if pick == "skip":
			g.press("skip")
		elif pick == "spell":
			var spell: String = g.offers[0].trim_prefix("spell/")
			g._take_reward(0)
			_check(g.spells.has(spell), "Keep the offered spell")
		else:
			g._take_reward(g.offers.find("gold"))
		g._take_reward(g.offers.find("gold"))
		_check(g.phase == "shop" and g.gold == 100 + gain, "Prize resolves once before market")
		g = Game.new(host)
		_check(g.phase == "shop" and g.gold == 100 + gain, "Continue at the market without a second prize")
	# A sweep gives a pack instead of the usual reward, with its original bounty.
	for free_play in [false, true]:
		_table()
		g.house_broken = free_play
		g.oath = 1 if free_play else 0
		g.game_no = Game.GAMES - 2
		g.won_last = true
		var bonus: int = 8 * g._bets()[0]
		_exit_dealer()
		g._continue_result()
		_check(g.phase == "sweep" and g.gold == 100 + bonus, "One Classic sweep bounty")
		g.press("sweep/1")
		_check(g.phase == "pack" and g.pack_left == 1, "Free regular patron pack")
		g._pack_pick(0)
		_check(g.phase == "shop" and g.patrons.size() == 1, "No additional choice after the pack")
	for kind in ["", "mid", "final"]:
		_table()
		g.oath = 1
		g.round_no = {"": 2, "mid": 3, "final": 8}[kind]
		g.rounds_done = g.round_no - 1
		g.next_dealer = "sorrel"
		g._begin_round()
		g.af_kind = ""
		g.won_last = true
		g.game_no = 10
		var low: int = g._bets()[0]
		_exit_dealer()
		if kind == "mid":
			_check(g.phase == "sweep" and g.gold == 100 + 6 * low, "Just the miniboss pack and bounty")
			_check(g._rider_lesson(), "Sorrel appears before the pack choice")
			var before: int = g.rng.state
			g.press("sweep/2")
			_check(g.hunt_story == 0 and g.phase == "sweep", "No click through the Hunt lesson")
			for page in Game.RIDER_STORY.size():
				_check(g.hunt_story == page, "Hunt lesson page %d" % page)
				if page % 2 == 0: g.key(KEY_ENTER)
				else: g.press("hunt_story")
			_check(not g._rider_lesson() and host.best.has(Game.RIDER_KEY) and g.rng.state == before, "Lesson finishes without rerolling")
			g.press("sweep/2")
			g.press("skip")
			_check(g.phase == "pack" and not g._pack_revealing(), "First Skip reveals all cards instead of declining")
			g.press("skip")
			_check(g.phase == "pack", "Quick repeat cannot discard a revealed prize")
			g.clock += 0.5
			g.press("skip")
		else:
			_check(g.phase == "reward", "Hunt dealer prize")
			g._take_reward(g.offers.find("gold"))
			_check(g.gold == 102 + low, "Only the chosen purse")
		_check(g.phase == ("won" if kind == "final" else "shop"), "Hunt leaves table after one prize " + kind)
		if kind == "final":
			_check(g._wins() == 1 and g._stats().crowns == 1, "Claiming the prize preserves the crown")
	_final()
	g.won_last = true
	g.game_no = 2
	g.phase = "result"
	g.dealer_stack = 0
	g._queen_check()
	g._after_game()
	_check(g.phase == "bet" and g._shadow() and g.dealer_stack > 0, "No prize between Queen forms")
	g.phase = "result"
	g.dealer_stack = 0
	g._queen_check()
	g._after_game()
	_check(g.phase == "reward", "One prize for Aurelith")
	g.press("skip")
	_check(g.phase == "dying" and g.house_broken, "Go straight to the ending")


func _market() -> void:
	_table()
	g.deck = [g._sample(12, 0, true), g._sample(7, 1), g._sample(7, 2), g._sample(12, 3)]
	g.deck[3].star = true
	_check(g._offer_hint("patron/magpie") == "1 shadow", "Magpie shows current shadows")
	_check(g._offer_hint("patron/banshee") == g._offer_hint("patron/magpie"), "Banshee shows the same count")
	_check(g._offer_hint("patron/salamander") == "2 sevens", "Count sevens")
	_check(g._offer_hint("patron/gancanagh") == "1 Queen", "Do not count stars as Queens")
	g.deck_id = "moon"
	g._fresh_run()
	_check(not g._unowned().has("gancanagh") and g._unowned().has("salamander"), "Moon Deck market")
	for oath in [0, 1]:
		_table()
		g.phase = "shop"
		g.next_dealer = "piper"
		g.oath = oath
		g.round_no = 1
		var predicted: int = g._next_low_bet()
		g._leave_shop()
		_check(g._bets()[0] == predicted, "First market includes the Piper's higher bet")
	for id in Game.FINAL_BOSSES:
		_table()
		g.phase = "shop"
		g.oath = 1
		g.round_no = Game.HUNT_LEN - 1
		g.final_boss = id
		g._reserve_next()
		var predicted: int = g._next_low_bet()
		g._leave_shop()
		_check(g._bets()[0] == predicted and g.first_guard, "Final market and initial guard for " + id)


func _spinner() -> void:
	for trick in [false, true]:
		for id in ["thorn", "moth", "cat", "toad"]:
			_table([id])
			g.dealer = "spinner"
			if trick:
				g.borrowed = ["coin_hag"]
			g._deal()
			_check(g.hag_took == id and not g.has(id), "Spinner suppresses " + id)
			g.mine = [g._sample(10, 0), g._sample(8, 1)]
			g.theirs = [g._sample(10, 2), g._sample(8, 3)]
			match id:
				"thorn":
					g._pay("lose", "", false, false)
					_check(g.gold == (88 if trick else 94), "Only the Hag can use a held Thorn")
				"moth":
					_check(g._dealer_limit() == (22 if trick else 21), "Only the Hag can use a held Moth")
				"cat":
					_check(g._outcome()[0] == ("lose" if trick else "push"), "Only the Hag can use a held Cat")
				"toad":
					g.theirs = [g._sample(2, 0), g._sample(3, 1), g._sample(4, 2), g._sample(5, 3), g._sample(2, 1)]
					_check(g._outcome()[0] == ("lose" if trick else "win"), "Only the Hag can use a held Toad")


# Start a real deal, then use known cards to isolate main-bet settlement.
func _hunt_deal(button: int, cash: int = 100) -> void:
	_table()
	g.round_no = 6
	g.oath = 1
	g.gold = cash
	g._to_bet()
	g.press("bet/%d" % button)
	g.mine = [g._sample(10, 1), g._sample(10, 2)]
	g.theirs = [g._sample(10, 0), g._sample(9, 2)]


func _pursuit() -> void:
	_table()
	host.best["cards_wins"] = 1
	host.best["cards_tip_sit"] = 1
	g.oath_sel = 0
	g._deck_go()
	_check(g._bet_names() == ["Low", "Bet", "High"] and g._bets() == [1, 2, 3], "Classic bets")
	_check(not host.best.has("cards_tip_pursuit"), "Classic does not consume the Hunt lesson")
	g.oath_sel = 1
	g._deck_go()
	_check(g.dealer == "sorrel" and g._bets() == [1, 3, 3] and g._bet_names() == ["Low", "High", "Pursuit"], "Three options at table one")
	_check(g.said.contains("Pursuit") and g.said.contains("3 gold") and g.said.contains("win 2") and g.said.contains("lose 5") and g.said.contains("full purse"), "Sorrel teaches the trade to a returning player")
	_check(not g._teach_pursuit(), "Sorrel does not repeat the lesson")
	g._deck_go()
	_check(not g.said.contains("Pursuit"), "Subsequent Hunts use regular greetings")
	g.house_broken = true
	g.round_no = Game.HUNT_LEN + 1
	g.queen_full = 2110
	g.gold = 2500
	g.next_dealer = "puck"
	g._begin_round()
	_check(g._bets() == [83, 166, 332] and g._bet_names()[2] == "High", "Free Play bets after the Hunt")
	g._bet(2)
	_check(g.stake == 332 and g.pursuit_unit == 0, "Free Play High is never Pursuit")
	_hunt_deal(2, 29)
	_check(g.phase == "bet" and g.gold == 29 and g.pursuit_unit == 0, "Cannot risk more than available")
	g.gold = 30
	g.wagers = ["court"]
	g.wager_on = "court"
	g._bet(2)
	_check(g.phase == "bet" and g.gold == 30, "Side bet fee reserved before Pursuit")
	g.wager_on = ""
	g._bet(2)
	_check(g.phase == "deal" and g.pursuit_unit == 10 and g.stake == 30, "Exact funds allow Pursuit")
	_hunt_deal(2)
	g._pay("win", "", false, false)
	_check(g.gold == 120 and g.dealer_stack == 50 and g.tally.back().amount == 20, "Pursuit earns 20 and drains 50")
	_hunt_deal(2)
	var rng_after_deal: int = g.rng.state
	_hunt_deal(1)
	_check(g.rng.state == rng_after_deal, "Matching High and Pursuit stakes deal the same seeded hand")
	g._pay("win", "", false, false)
	_check(g.stake == 30 and g.gold == 130 and g.dealer_stack == 70, "High pays the ordinary 30")
	_hunt_deal(2)
	g._pay("lose", "", false, false)
	_check(g.gold == 70 and g.dealer_stack == 130 and g.queen_full == 100, "All 30 pass above the starting purse")
	g._to_bet()
	g.save_market()
	g = Game.new(host)
	_check(g.phase == "bet" and g.pursuit_unit == 0 and g.dealer_stack == 130 and g.queen_full == 100, "Surplus survives a checkpoint without changing the usual cap")
	g._bet(0)
	g._pay("lose", "", false, false)
	_check(g.dealer_stack == 130 and g.gold == 60, "Low does not accidentally erase the surplus")
	_hunt_deal(1)
	g.dealer_stack = 98
	g._pay("lose", "", false, false)
	_check(g.gold == 70 and g.dealer_stack == 100, "High refills only up to the ordinary cap")
	_hunt_deal(2)
	g.warded = true
	g._pay("lose", "", false, false)
	_check(g.gold == 100 and g.dealer_stack == 100, "Ward prevents both sides of a loss")
	_hunt_deal(2)
	g._pay("push", "", false, false)
	_check(g.gold == 100 and g.dealer_stack == 100, "No transfer on a push")
	_hunt_deal(2)
	g.mine[0].silver = true
	g._pay("lose", "", false, false)
	_check(g.gold == 85 and g.dealer_stack == 115, "Transfer only what Silver actually costs")
	_hunt_deal(2)
	g.stake *= 2
	g.doubled = true
	g._pay("win", "", false, false)
	_check(g.gold == 150 and g.dealer_stack == 20, "A double adds the extra stake once")
	_hunt_deal(2)
	g._pay("win", "", true, false)
	_check(g.gold == 135 and g.dealer_stack == 35, "Natural bonus kept")
	_hunt_deal(2)
	g.patrons = ["thorn", "leprechaun"]
	g._pay("win", "", false, false)
	_check(g.gold == 150 and g.dealer_stack == 20 and g.lep_pot == 5, "Trade follows multipliers and precedes the pot")
	_hunt_deal(2)
	g.boss = "final"
	g.first_guard = true
	g.queen_full = 80
	g.dealer_stack = 80
	g._pay("win", "", false, false)
	_check(g.gold == 120 and g.guard_blocked and g.dealer_stack == 40, "Pursuit respects the first guard")
	_hunt_deal(2)
	g.boss = "mid"
	g._pay("lose", "", false, false)
	_check(g.gold == 70 and g.dealer_stack == 130 and g.queen_full == 130, "Boss bar still grows")
	_hunt_deal(2)
	g.split_done = [{"cards": [g._sample(10, 1), g._sample(8, 0)], "stake": 30, "doubled": false}]
	g._finish()
	_check(g.gold == 90 and g.dealer_stack == 80, "Both split hands settle with the same Pursuit terms")


func _pack_sales() -> void:
	_table(["magpie", "cat"])
	g.seats = 2
	g.phase = "shop"
	g.shop_items = [{"kind": "pack", "id": "patron", "price": 6, "sold": false}]
	g.press("seat/0")
	g.press("buy/0")
	g.pack_choices = ["patron/bee", "patron/squirrel", "patron/harper"]
	g.rented = [["patron", "cat", 0], ["spell", "flip", 0]]
	var original: Array = g.pack_choices.duplicate()
	_check(g.sell_what == "" and g.gold == 94 and g.phase == "pack", "New pack clears a shop selection")
	g.press("pack/0")
	_check(g.pack_choices == original and g.pack_left == 1, "Full seats do not consume a pick")
	g.press("seat/0")
	_check(g._sale_label().contains("Magpie") and g.gold == 94, "Selecting previews a price")
	g.press("seat/0")
	_check(g.sell_what == "", "Selecting again cancels")
	g.press("seat/1")
	g.press("sell")
	g.press("sell")
	# At market 3 Cat Sith costs ceil(7 * 1.30) = 10. Only one of the two presses sells it.
	_check(g.patrons == ["magpie"] and g.gold == 94 + 5, "One sale, one credit")
	_check(g.phase == "pack" and g.pack_choices == original and g.pack_left == 1, "Patron sale preserves cards and pick count")
	g.press("pack/2")
	_check(g.patrons == ["magpie", "harper"] and g.phase == "shop" and g.sell_what == "", "Keep a patron without skipping")
	g.max_spells = 2
	g.spells = ["flip", "peek"]
	g.seals = {"flip": "gold"}
	g.charges = {"flip": 0, "peek": 1}
	g.resume_to = "enter_shop"
	g._open_pack("mega_spell")
	g.pack_choices = ["spell/ward", "spell/echo", "spell/trim", "spell/redraw", "spell/hex"]
	original = g.pack_choices.duplicate()
	g.press("cast/flip")
	_check(g._sale_label().contains("Flip") and g.spells.size() == 2, "Spent spell can be selected")
	g.press("sell")
	_check(g.phase == "pack" and g.pack_left == 2 and g.pack_choices == original, "Free mega pack retains both picks")
	_check(g.spells == ["peek"] and not g.charges.has("flip") and not g.seals.has("flip") and g.gold == 99 + Game.SELL_SPELL, "Sold spell leaves no seal or charge")
	_check(g.rented.is_empty(), "Both sold rentals are retired")
	g.press("pack/0")
	_check(g.spells == ["peek", "ward"] and g.pack_left == 1 and g.phase == "pack", "First mega pick uses the empty slot")
	g.press("cast/peek")
	g.press("sell")
	g.press("pack/0")
	_check(g.spells == ["ward", "echo"] and g.phase == "shop" and g.pack_left == 0, "Second pick returns to the correct market")
	_table(["leprechaun"])
	g.lep_pot = 19
	g.resume_to = "shop"
	g._open_pack("patron")
	g.press("seat/0")
	g.press("sell")
	_check(g.gold == 119 and g.lep_pot == 0, "Pack sale honours the Leprechaun pot")
	g.press("cast/peek")
	g.press("pack_reveal")
	g.clock += 0.5
	g.press("skip")
	_check(g.sell_what == "" and g.spells.has("peek") and g.gold == 119, "Skip never sells a selection")


func _spell_slots() -> void:
	for deck in Game.DECKS:
		for level in Game.OATHS.size():
			host.best = {"cards_unlocked": Game.UNLOCKS.duplicate()}
			g = Game.new(host)
			g.deck_id = deck
			g.oath = level
			g.rng.seed = 7524
			g._fresh_run()
			var limit := 3 if level >= 4 else 4
			var where := "%s oath %d" % [deck, level]
			_check(g.max_spells == limit and g._spells_used() <= limit, "Spell capacity " + where)
			_check(g.spells == (["flip", "peek", "redraw"] if deck == "bones" else ["flip", "peek"]), "Opening spells " + where)
			_check(g.spell_keys() == "1-%d" % limit, "Spell keys " + where)
	for level in [0, 1, 4]:
		_table()
		g.oath = level
		g._fresh_run()
		g.resume_to = "shop"
		g._gain_spell("ward")
		if level < 4:
			g._gain_spell("trim")
		_check(g._spells_used() == g.max_spells and g.phase == "shop", "Fill the last paid slot")
		var held: Array = g.spells.duplicate()
		g._gain_spell("echo")
		_check(g.phase == "swap" and g.spells == held, "No automatic replacement at capacity")
		g._swap(0)
		_check(g.spells.has("echo") and not g.spells.has("flip") and g._spells_used() == g.max_spells, "Swap at the limit")
		g.dark.append("spell/echo")
		g._gain_spell("redraw")
		_check(g.spells.has("redraw") and g._spells_used() == g.max_spells and g.spells.size() == g.max_spells + 1, "Dark spells still free up a slot")
	_table()
	g.phase = "bet"
	g.max_spells = 5
	g.spells = ["flip", "peek", "redraw", "trim", "echo"]
	host.best["glimmerjack_market"] = g._snapshot("bet")
	g = Game.new(host)
	_check(g.spells.size() == 5 and g.max_spells == 5 and g.spell_keys() == "1-5", "Keep an old five-slot run")
	g._fresh_run()
	_check(g.max_spells == 4 and g.spells == ["flip", "peek"], "An old save cannot raise the next run's limit")


func _free_play() -> void:
	for mode in [0, 1]:
		_table()
		g.oath = mode
		g.round_no = Game.RUN_LEN + 1 if mode == 0 else Game.HUNT_LEN
		g.rounds_done = g.round_no
		g.queen_full = 2110
		g.house_broken = true
		g.gold = 100000000000000
		g.phase = "won"
		g.press("keep")
		_check(g._next_low_bet() >= 83, "First Free Play Low scales to final purse")
		var last_low := 0
		for depth in range(1, 10):
			var previous: int = g.queen_full
			g.next_dealer = "piper" if depth == 2 else "puck"
			var low: int = g._next_low_bet()
			_check(low > last_low, "Low rises at the next funded table %d" % depth)
			last_low = low
			if depth <= 3:
				_check(low == [83, 1328, 9296][depth - 1], "Piper doubles only her own table")
			var purse: int = g._next_free_purse()
			g.save_market()
			g = Game.new(host)
			_check(g._next_free_purse() == purse and g._next_low_bet() == low, "Preview survives Market resume")
			g._leave_shop()
			_check(g.fp_depth == depth and g.queen_full == purse and g.dealer_stack == purse and purse >= mini(Game.FREE_PURSE_LIMIT, ceili(previous * 1.25)), "Free Play purse %d" % depth)
			_check(g._bets() == [low, 2*low, 4*low], "Preview matches first deal even at Piper")
			_check(not g.borrowed.has("piper") and not g.borrowed.has(g.dealer), "No unquoted Piper or duplicate power")
			if depth >= 2:
				_check(g._trick("puck") and (depth < 3 or g._trick("moth_queen")), "Crowned tricks by depth")
				_check(g._house_kinds().get("flame", 0) == mini(38, 7 * (depth - 1)), "Progressive Moth Flames")
			_check(g._stats().get("free_play", 0) == depth - 1, "Arrival alone isn't a record")
			for number in [5, 6, 10, 40, 100]:
				g.game_no = number
				g.phase = "result"
				g._after_game()
				_check(g.phase == "bet" and g.game_no == number + 1 and g._bets() == [low, 2*low, 4*low], "No expiry or stake creep after deal %d" % number)
			if depth == 3:
				host.best["glimmerjack_market"] = g._snapshot("bet")
				g = Game.new(host)
				_check(g.phase == "bet" and g.game_no == 101 and g._bets()[0] == low and g.queen_full == purse, "Free Play hand resume")
			g.dealer_stack = 0
			g.phase = "result"
			g._continue_result()
			_check(g.phase == "reward", "Late clear earns the dealer reward")
			g.press("skip")
			_check(g.phase == "shop" and g._stats().get("free_play", 0) == depth, "Count actual defeats")
		g._leave_shop()
		g.game_no = 26
		g.gold = g._bets()[0]
		g.dealer_stack = 1
		g.phase = "result"
		g._after_game()
		_check(g.phase == "bet" and g.game_no == 27, "Exact Low is enough after 26 deals")
		g.gold -= 1
		g.phase = "result"
		g._after_game()
		_check(g.phase == "over" and g.gold > 0 and g.over_why != "" and g._stats().free_play == 9, "Cannot cover Low, no record on partial clear")

	_table()
	g.house_broken = true
	g.fp_depth = 1
	_check(not g._dealer_hits(17), "First Free Play dealer still stands at 17")
	g.fp_depth = 2
	_check(g._dealer_hits(17) and not g._dealer_hits(20), "Later dealers try to match the best live hand")
	g.stalled = true
	_check(not g._dealer_hits(16), "Stall still shortens the draw")
	g.stalled = false
	g.hushed = true
	g.hush_at = g.theirs.size()
	_check(g._dealer_hits(17), "Hush still allows one more card")
	g.hush_at -= 1
	_check(not g._dealer_hits(17), "Hush stops the next draw")
	g.hushed = false
	g.theirs[0]["hk"] = "flame"
	_check(g._dealer_limit() == 22, "Only a Flame in hand raises the dealer limit")
	g.borrowed = ["moth_queen"]
	_check(g._dealer_limit() == 23, "Flame and Moth Queen stack")
	g.house_broken = false
	_check(not g._dealer_hits(17) and not g._house_kinds().has("flame"), "Crowned Free Play pressure cannot leak into the campaign")

	# Past eight, stakes still climb. Crossing the denomination boundary
	# must not lose money, move mid-deal or apply twice after a save.
	_table()
	g.house_broken = true
	g.fp_depth = 8
	g.round_no = 18
	g.fp_unit = 30000000000
	g.queen_full = 360000000000
	g.gold = 5555555555555
	g.peak_gold = g.gold
	g.lep_pot = 1000001
	g.best_win = 1000000000
	g._stat_max("payout", g.best_win)
	g.dealer_stack = 0
	g.next_dealer = "puck"
	g._enter_shop()
	_check(g.gold_power == 6 and g.gold == 5555556 and g.lep_pot == 2, "High-stakes exchange rounds up")
	_check(g._next_low_bet() == 1500000 and g._next_free_purse() == 18000000, "Keep raising beyond eight")
	g._stat_max("payout", 1)
	_check(g._stats().payout == 1000000000, "Smaller payout cannot replace the record")
	g._stat_max("payout", 1001)
	_check(g._stats().payout == 1001 and g._stats().payout_power == 6, "Record preserves denomination")
	g = Game.new(host)
	_check(g.gold_power == 6 and g.gold == 5555556 and g._next_low_bet() == 1500000, "Deep Free Play reload")
	g._leave_shop()
	_check(g._bets()[0] == 1500000 and g.gold_power == 6 and g.queen_full == 18000000, "Deep preview matches")
	g._fresh_run()
	_check(g.gold_power == 0, "New run starts with ordinary gold")

	# Model the reported Piper position with five ordinary wins and 2,592 left.
	_table()
	g.house_broken = true
	g.oath = 1
	g.round_no = Game.HUNT_LEN + 3
	g.fp_depth = 3
	g.fp_unit = 324
	g.dealer = "piper"
	g.borrowed = ["thorn_queen"]
	g.game_no = 1
	g.gold = 35573
	g.dealer_stack = 5832
	g.queen_full = g.dealer_stack
	g._to_bet()
	for number in range(1, 7):
		_check(g.phase == "bet" and g.game_no == number and g._bets() == [648,1296,2592], "Piper fixed Low, deal %d" % number)
		if number == 6:
			_check(g.gold == 38813 and g.dealer_stack == 2592, "Five wins leave the reported position playable")
			host.best["glimmerjack_market"] = g._snapshot("bet")
			g = Game.new(host)
			_check(g.phase == "bet" and g.game_no == 6 and g._bets()[2] == 2592 and g.dealer_stack == 2592, "Continue after deal five")
		g._bet(2 if number == 6 else 0)
		g.mine = [g._sample(10, 1), g._sample(10, 2)]
		g.theirs = [g._sample(12, 0), g._sample(9, 2)]
		g._thorn(g.theirs[0])
		_check(g.stake == (2592 if number == 6 else 648), "No forced mid-hand raise")
		g._settle("win", "")
		g._tally_skip()
		g._after_game()
	_check(g.dealer_stack == 0 and g.phase == "farewell", "Piper can be beaten on deal six")
	g._continue_result()
	_check(g.phase == "reward", "Piper pays a single prize")

	# Keep at least one funded bet when clearing a table on a small bankroll.
	# Buying, selling and loading a checkpoint must not move the Market quote.
	_table()
	g.oath = 1
	g.house_broken = true
	g.round_no = Game.HUNT_LEN + 4
	g.fp_unit = 240
	g.fp_depth = 4
	g.queen_full = 3200
	g.dealer_stack = 0
	g.gold = 1001
	g.next_dealer = "piper"
	g._enter_shop()
	_check(g._next_low_bet() == 1000, "Even Piper is affordable on entering the Market")
	g.gold -= 5
	g.save_market()
	g = Game.new(host)
	_check(g.phase == "shop" and g.gold == 996 and g._next_low_bet() == 1000, "Spending and saving cannot discount Low")
	g.gold += 10
	_check(g._next_low_bet() == 1000, "Selling does not raise Low")
	g.patrons = ["horn", "echo"]
	var one_horn: int = g._next_free_purse()
	g.patrons.reverse()
	var two_horns: int = g._next_free_purse()
	_check(two_horns == ceili(one_horn * 1.5), "Market updates when Echo copies Horn")
	g._leave_shop()
	_check(g.phase == "bet" and g._bets()[0] == 1000 and g.dealer_stack == two_horns, "Matching quote after reordering")

	for ranks in [[10, 10], [10, 8], [9, 9], [8, 8]]:
		_table()
		g.house_broken = true
		g.game_no = 12
		g.fp_depth = 1
		g.fp_unit = 3
		g.dealer_stack = 70
		_split(ranks[0], ranks[1])
		var net: int = (ranks[0] + ranks[1] - 18) * 6
		_check(g.gold == 100 + net and g.dealer_stack == 70 - net - (9 if net > 0 else 0), "One Free Play drain per profitable split")

	_table()
	g.dealer = "thorn_queen"
	g._thorn(g._sample(11, 2))
	_check(g.stake == 9, "Campaign Thorns still raise the bet")
	g.house_broken = true
	g.fp_unit = 3
	g.fp_depth = 1
	g.stake = 3
	g.dealer_stack = 50
	g.theirs = [g._sample(12, 0), g._sample(9, 2)]
	g._pay("lose", "", false, false)
	_check(g.gold == 97 and g.dealer_stack == 56, "Thorns restore extra purse without charging the player")
	g.dealer_stack = 99
	g._pay("lose", "", false, false)
	_check(g.gold == 94 and g.dealer_stack == 100, "Thorns respect the opening purse")
	g.won_last = true
	g.game_no = 9
	_check(g._free_drain() == 0, "No early table drain")
	g.game_no = 10
	g._score_final_deal(g.gold)
	_check(g.dealer_stack == 100, "No extra drain on even split")
	g._score_final_deal(g.gold - 1)
	_check(g.dealer_stack == 97 and g.gold == 94, "One Low of extra damage only on a net win")
	g.game_no = 11
	g._score_final_deal(g.gold - 1)
	_check(g.dealer_stack == 91 and g.gold == 94, "Next win drains two Low bets")
	g.game_no = 101
	g._score_final_deal(g.gold - 1)
	_check(g.dealer_stack == 0 and g.gold == 94, "Drain never goes negative or mints gold")

	# Even at the old maximum purse a weak winning hand can make progress.
	g.queen_full = Game.FREE_PURSE_LIMIT
	g.dealer_stack = g.queen_full
	g.fp_unit = 1000000
	for number in range(10, 21):
		g.game_no = number
		g._score_final_deal(g.gold - 1)
	_check(g.dealer_stack == 0 and g.gold == 94, "Legacy late tables can be cleared without printing gold")

	# Prior builds saved the fixed unit. Very old saves can still lack it.
	_table()
	g.house_broken = true
	g.fp_depth = 2
	g.round_no = 10
	g.game_no = 2
	g.phase = "bet"
	var old: Dictionary = g._snapshot("bet")
	old.erase("fp_unit")
	host.best["glimmerjack_market"] = old
	g = Game.new(host)
	_check(g.fp_unit == 26 and g._bets()[0] == 26, "Legacy Free Play save keeps its current minimum")
	g.wagers = ["court"]
	g.wager_on = "court"
	g.gold = 27
	_check(g._selected_wager_fee() == 0, "Reserve at least Low for the hand")
	g._bet(0)
	_check(g.stake == 26 and g.wager_paid == 0, "A wager cannot reduce the Free Play minimum")


func _live_bonuses() -> void:
	_table(["echo", "horn"])
	g.rounds_done = 5
	_check(g._patron_value("horn") == "x3" and g._patron_status("echo", false, 0).contains("x3"), "Echo copies live Horn")
	g._pay("win", "", false, false)
	_check(g.gold == 118, "Shown Horn bonus matches the payout")
	g.patrons.reverse()
	_check(g._patron_value("horn") == "x2", "Reorder recalculates the Horn")
	g.patrons = ["echo"]
	_check(g._patron_value("horn", true) == "x3", "Market accounts for trailing Bells")
	_table(["harper", "bee", "moonhare"])
	g.harp_stacks = 5
	g.bee_stacks = 3
	g.moon_run = 2
	_check(g._patron_value("harper") == "x3.5" and g._patron_value("bee") == "x1.3", "Show current permanent bonuses")
	_check(g._patron_status("moonhare").begins_with("Next win x2"), "Distinguish the next win from the last one")
	host.best["glimmerjack_market"] = g._snapshot("bet")
	g = Game.new(host)
	_check(g._patron_value("harper") == "x3.5" and g._patron_value("bee") == "x1.3" and g._patron_value("moonhare") == "x2", "Resume with accurate multipliers")


func _run_records() -> void:
	_table()
	var unique := []
	for name in Game.AF_CAST:
		var quote: String = Game.RunRecord.LINES.get(name, "")
		_check(not quote.is_empty() and not unique.has(quote), "Unique quote for " + name)
		unique.append(quote)
		var picture: String = "queen" if name == "shadow_queen" else name
		var tex: Texture2D = load("res://art/arcade/dealers/%s/portrait.png" % picture)
		g.queen_phase = Game.SHADOW_AT if name == "shadow_queen" else 0
		for time in [0.0, 1.0, 3.9]:
			var cell: Vector2 = g._portrait_cell(picture, "talking", time)
			_check(tex != null and Rect2(Vector2.ZERO, tex.get_size()).encloses(Rect2(cell*128, Vector2(128,128))), "Valid portrait in " + name)
	_table()
	g.dealer_stack = 1
	g.game_no = Game.GAMES
	g._advance()
	_check(g.phase == "shop" and g.rounds_done == 1 and g.beaten.is_empty(), "Outlasting is not a defeat")
	g.dealer_stack = 0
	g._enter_shop()
	_check(g.beaten.size() == 1, "Empty purse on the record")
	g = Game.new(host)
	_check(g.beaten.size() == 1 and g.legacy_clears == 0, "Accurate record on resume")
	var old: Dictionary = g._snapshot("shop")
	old.erase("legacy_clears")
	host.best["glimmerjack_market"] = old
	g = Game.new(host)
	_check(g.legacy_clears == 1 and g.beaten.size() == 1, "Keep ambiguous older results labelled as clears")


func _stake_reserve() -> void:
	for mode in [0, 1]:
		_table()
		g.oath = mode
		g.round_no = 1
		g.rounds_done = 1
		g.next_dealer = "piper"
		g.phase = "shop"
		var low: int = g._next_low_bet()
		_check(low == (4 if mode == 0 else 5), "Piper doubles next Low before Hunt growth")
		g.gold = 4 + low
		g.shop_items = [
			{"kind":"patron","id":"jay","price":4,"sold":false},
			{"kind":"wager","id":"long","price":1,"sold":false},
			{"kind":"pack","id":"spell","price":1,"sold":false}]
		g._buy(0)
		g._buy(1)
		g._buy(2)
		_check(g.gold == low and g.patrons == ["jay"] and g.wagers.is_empty() and g.phase == "shop", "Only spend down to the exact minimum")
		_check(not g.shop_items[1].sold and not g.shop_items[2].sold, "Blocked offers are kept in stock")
		g._reroll()
		_check(g.rerolls == 1 and g.gold == low, "Jay may reroll for free at the reserve")
		var state: int = g.rng.state
		g._reroll()
		_check(g.rerolls == 1 and g.gold == low and g.rng.state == state, "Paid reroll preserves stock and gold when blocked")
		g.press("seat/0")
		g.press("sell")
		_check(g.gold > low and g._market_allows(1), "Selling unlocks spending immediately")
		g.patrons = ["fetch"]
		g.gold = low + 1
		g.held = [{"id":"crystal","dark":false}]
		g._held_press(0)
		_check(g.held.size() == 1 and g.gold == low + 1, "Fetch cannot spend reserved funds in the shop")
		g._leave_shop()
		g._held_press(0)
		_check(g.phase == "bet" and g.held.size() == 2 and g.held[1].dark and g.gold == low + 1, "Fetch cannot spend reserved funds before the bet")
		g.gold = low
		g.wagers = ["long"]
		g.wager_on = "long"
		g._bet(0)
		_check(g.phase == "deal" and g.stake == low and g.wager_paid == 0, "Side wager cannot take the main stake")
	_table()
	g.phase = "shop"
	g.next_dealer = "piper"
	g.rounds_done = 3
	g.dark = ["spell/flip"]
	g.gold = g._next_low_bet() + 2
	_check(not g._market_allows(2) and g._market_allows(1), "Shadow toll is deducted before the next bet")
	g.rented = [["spell", "flip", 1]]
	_check(g._market_allows(2), "A seal leaving with a rental does not raise the reserve")
	g.patrons = ["pixie"]
	g.rented = []
	_check(g._market_allows(2) and not g._market_allows(3), "Pixie can cover a toll but cannot spend principal")
	_table()
	g.oath = 1
	g.round_no = 2
	g.rounds_done = 2
	g.phase = "shop"
	g.next_dealer = "moth_queen"
	g.market_tricks = ["piper"]
	var price: int = g._next_low_bet()
	g.gold = price
	g.save_market()
	g = Game.new(host)
	_check(g.market_tricks == ["piper"] and g._next_low_bet() == price, "Borrowed Piper survives the shop checkpoint")
	g._leave_shop()
	_check(g.borrowed == ["piper"] and g._bets()[0] == price and g.phase == "bet", "Reserved price equals the actual mini-boss bet")
	_table()
	g.gold = 0
	var legacy: Dictionary = g._snapshot("bet")
	legacy.erase("stake_reserved")
	host.best["glimmerjack_market"] = legacy
	g = Game.new(host)
	_check(g.gold == 1 and g.phase == "bet", "Recover a pre-fix Classic bet saved without usable gold")
	g._bet(0)
	_check(g.stake == 1 and g.phase == "deal", "A recovered Classic bet can actually be played")
	_table()
	g.gold = 0
	g._to_bet()
	_check(g.phase == "over" and g.gold == 0, "No free bailout on a new loss")


func _long_hand_limits() -> void:
	for team in [[], ["moth"], ["kelpie"]]:
		for total in range(20, 25):
			_table(team)
			g.mine = [g._sample(2, 0), g._sample(3, 1), g._sample(4, 2), g._sample(5, 3), g._sample(total - 14, 0)]
			g.wager_on = "long"
			g.wager_paid = g._wager_cost()
			var safe: bool = total <= g._limit()
			g._wager_end()
			_check(g.gold == (100 + g.stake * 5 if safe else 100) and g._wager_end() == "", "Long Hand at %d with %s pays once only within the limit" % [total, team])


func _initialize() -> void:
	seed(10455)
	host = Host.new()
	host.touch = true
	_spell_slots()
	_free_play()
	_run_records()
	_live_bonuses()
	_pursuit()
	_pack_sales()
	_wagers()
	_stake_reserve()
	_long_hand_limits()
	_splits()
	_copies()
	_patrons()
	_queen_deals()
	_bosses()
	_checkpoints()
	_moon_hare()
	_late_hunt()
	_dealer_rewards()
	_market()
	_spinner()
	g = null
	host.free()
	print("Balance checks: ", "FAIL" if failed else "PASS", " (", checks, ")")
	quit(1 if failed else 0)
