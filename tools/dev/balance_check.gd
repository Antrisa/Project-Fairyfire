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


func _bosses() -> void:
	_final()
	g.stake = 90
	g._finish()
	_check(g.gold == 190 and g.dealer_stack == 50 and g.guard_blocked, "Guard limits damage, not winnings")
	g._take_from_dealer(60, false)
	_check(g.dealer_stack == 0, "Only the first win is guarded")
	for bypass in ["double", "21", "minus"]:
		_final()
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


func _hunt_rewards() -> void:
	_table()
	g.game_no = 10
	_check(g._purse_damage() == 0, "Classic tables never use the Hunt reward")
	g.oath = 1
	g.game_no = 9
	_check(g._purse_damage() == 0, "No change for the first nine deals")
	g.game_no = 10
	_check(g._purse_damage() == g._bets()[0], "A long Hunt table loses one low bet")
	g.house_broken = true
	_check(g._purse_damage() == 0, "No damage in Free Play")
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
		g._offer_rewards()
		g.dealer_stack = 1
		var gain: int = g._reward_gold()
		g._take_reward(g.offers.find("gold"))
		_check(g.phase == "farewell" and g.dealer_stack == 0 and g.gold == 100 + gain, "Purse finishes " + kind)
		g.clock = g.af_at + Game.AF_EXIT_SECONDS
		g.update(0.05)
		var destination: String = {"": "shop", "mid": "sweep", "final": "won"}[kind]
		_check(g.phase == destination and not g.purse_finished, "One reward before " + destination)
		if kind == "final":
			_check(g._wins() == 1 and g._stats().crowns == 1, "A reward can finish a crowned Hunt")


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


func _initialize() -> void:
	seed(10455)
	host = Host.new()
	host.touch = false
	_wagers()
	_splits()
	_copies()
	_patrons()
	_bosses()
	_checkpoints()
	_hunt_rewards()
	_market()
	_spinner()
	g = null
	host.free()
	print("Balance checks: ", "FAIL" if failed else "PASS", " (", checks, ")")
	quit(1 if failed else 0)
