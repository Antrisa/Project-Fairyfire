extends SceneTree

# Real settlement paths with in-memory profiles. No Steam client and no files.
const Host = preload("res://scripts/host.gd")
const Game = preload("res://scripts/arcade_cards.gd")
const Feast = preload("res://scripts/patron_feast.gd")
var h
var g
var n := 0
var errors := 0

func check(value: bool, label: String) -> void:
	n += 1
	if not value:
		errors += 1
		push_error(label)

func table(team: Array = []) -> void:
	h.best = {"cards_first_hand":true}
	g = Game.new(h)
	g.rng.seed = 1140
	g._fresh_run()
	g.felt_at = Rect2(10,29,456,319)
	g.phase = "turn"
	g.round_no = 3
	g.dealer = "sorrel"
	g.borrowed = []
	g.stake = 6
	g.gold = 100
	g.oath = 0
	g.dealer_stack = 4000
	g.queen_full = 4000
	g.mine = [g._card(10,1),g._card(10,2)]
	g.theirs = [g._card(10,0),g._card(9,2)]
	g.patrons = team.duplicate()

var seen := {}

func award(id: String, expected := true) -> void:
	var earned: bool = h.achievements.earned.has("GJ_" + id)
	check(earned == expected, "%s expected=%s earned=%s" % [id, expected, h.achievements.earned])
	if earned:
		seen[id] = true

func run_checks() -> void:
	h = Host.new()
	table()
	check(h.achievements.earned.is_empty(), "Fresh profile")
	var old := {"cards_oath_hunt":1, "cards_oath_sel":6, "cards_won_unknown":1, "cards_stats":{"free_play":3, "payout":999}}
	h.best = old.duplicate(true)
	g = Game.new(h)
	check(h.achievements.earned.is_empty(), "No credit for chosen Oath, fake deck, 3 clears or 999 gold")
	old.merge({"cards_stats":{"wins":2, "free_play":8, "payout":1, "payout_power":6},
		"cards_unlocked":{"patron/heron":true}, "cards_wins":4, "minus21":1,
		"cards_won_fair":1, "cards_won_seelie":1, "cards_won_unseelie":1, "cards_oath_seelie":6}, true)
	h.best = old.duplicate(true)
	g = Game.new(h)
	var retro := ["FIRST_GOLD", "TABLE_TURNS", "NAME_RECLAIMED", "OUTRUN_HUNT", "AFTER_HOURS",
		"HOUSE_FOLDS", "HOLD_NERVE", "GRAND_GESTURE", "THREE_OF_A_KIND", "OATHKEEPER"]
	check(h.achievements.earned.size() == 10, "Only the ten provable awards")
	for id in retro:
		award(id)
	g = Game.new(h)
	check(h.achievements.earned.size() == 10, "Idempotent migration")
	h.achievements.account = "first"
	g = Game.new(h)
	check(h.achievements.earned.size() == 10, "First account claims pre-update progress")
	h.achievements.account = "second"
	g = Game.new(h)
	check(h.achievements.earned.is_empty(), "Separate Steam user")
	h.achievements.account = "first"
	g = Game.new(h)
	check(h.achievements.earned.size() == 10, "Returning owner")
	seen.clear()
	table()
	g.deck_id = "fair"
	g._record_queen_win()
	award("NAME_RECLAIMED")
	award("OUTRUN_HUNT", false)
	g.deck_id = "unseelie"
	g.oath = 1
	g._hunt_won()
	award("OUTRUN_HUNT")
	g.oath = 5
	g._hunt_won()
	award("OATHKEEPER", false)
	award("THREE_OF_A_KIND", false)
	g.deck_id = "seelie"
	g.oath = 6
	g._hunt_won()
	award("OATHKEEPER")
	award("THREE_OF_A_KIND")
	for depth in [3,4,7,8]:
		table()
		g.house_broken = true
		g.fp_depth = depth
		g._enter_shop()
		award("AFTER_HOURS",depth >= 4)
		award("HOUSE_FOLDS",depth >= 8)
	table()
	g.mine = [g._card(10,1,true),g._card(6,1,true),g._card(5,2,true)]
	g._finish()
	award("TABLE_TURNS")
	award("FIRST_GOLD")
	award("HOLD_NERVE")

	table()
	g.mine = [g._card(10,1),g._card(10,2),g._card(2,0)]
	g.theirs = [g._card(10,0),g._card(7,1)]
	g.charges = {"flip":1}
	g.spells = ["flip"]
	check(g._my_total() == 22, "Flip before")
	g._cast("flip")
	check(g._my_total() == 18, "Flip after")
	g._finish()
	check(g.last_how == "win","Back Under")
	award("BACK_UNDER")

	table()
	g.mine = [g._card(7,0),g._card(7,1),g._card(2,3)]
	g.theirs = [g._card(7,2),g._card(10,1)]
	g.charges = {"swap":1}
	g.spells = ["swap"]
	g._cast("swap")
	check(g._my_total()==21 and g.mine[-1].rank==7 and g.theirs[0].rank==2,"Switched seven")
	g.theirs.append(g._card(6,1))
	g._finish()
	check(g.last_how=="win","Steal Her Seven")
	award("STEAL_SEVEN")

	table()
	g.mine = [g._card(10,0),g._card(8,2)]
	g.theirs = [g._card(10,1),g._card(7,2)]
	g.split_done = [{"cards":[g._card(10,2),g._card(9,1)],"stake":500,"doubled":false}]
	g.stake = 500
	g.gold = 2000
	g._finish()
	check(g.gold == 3000 and g.win_run==2 and g._stats().get("wins",0)==1, "Double Trouble, two wins in one deal")
	award("DOUBLE_TROUBLE")
	award("GRAND_GESTURE")
	table()
	g.mine = [g._card(10,0),g._card(7,2)]
	g.theirs = [g._card(10,1),g._card(7,3)]
	g.split_done = [{"cards":[g._card(10,2),g._card(9,1)],"stake":6,"doubled":false}]
	g._finish()
	check(g.win_run==1 and g.gold==106 and g._stats().get("wins",0)==1,"One win and one push is also a positive deal")
	award("DOUBLE_TROUBLE",false)

	table(["echo","heron"])
	g.mine = [g._card(10,0),g._card(6,1)]
	g.theirs = [g._card(10,1),g._card(7,0),g._card(6,1)]
	g._finish()
	check(g._n("heron")==2 and g.last_how=="win" and g.gold == 124,"Better Together, Heron and Bell x4")
	award("BETTER_TOGETHER")

	table()
	g.oath=1
	g.round_no=4
	g.boss=""
	g.held=[{"id":"false_trail","dark":false}]
	g.ride_left=1
	g._throw_trail(0)
	check(g.ride_left==9 and g.trail_spent and g.held.is_empty(),"Wrong Way!")
	award("WRONG_WAY")

	table(["matchmaker"])
	g.phase = "deal"
	g.mine = [g._card(12,0),g._card(13,1)]
	g._run("check")
	check(g.royal_open and g._my_total()==21 and g.last_how=="win","A Royal Match")
	award("ROYAL_MATCH")

	table(["mimic","moonhare"])
	g.phase="shop"
	var initial: int = g.seats
	g.press("seat/0")
	g.press("mimic_feed")
	check(Feast.previewing(g) and g.mimic_meal=="", "Mimic preview does not count")
	award("TABLE_FOR_ONE_LESS",false)
	g.press("mimic_confirm")
	check(g.patrons==["mimic"] and g.mimic_meal=="moonhare" and g.seats==initial-1,"Table for One Less")
	award("TABLE_FOR_ONE_LESS")
	g.phase="turn"
	g.moon_run=2
	check(is_equal_approx(g._run_multiplier("moonhare"),3.0),"Mimic alternate path")
	g._finish()
	check(g.gold==118 and g.last_how=="win","Hare Raising with Mimic")
	award("HARE_RAISING")
	table(["moonhare"])
	g.moon_run=4
	g._finish()
	check(g.gold==118 and g.last_how=="win","Hare Raising with Moon Hare")
	award("HARE_RAISING")

	table()
	g.mine[0]["gilt"]=true
	g.mine[0]["rainbow"]=true
	g._finish()
	check(g.gold==111 and g.last_how=="win","Pot of Gold, x1.5 then +2")
	award("POT_OF_GOLD")
	table()
	g.mine[0]["gilt"]=true
	g.mine[1]["rainbow"]=true
	g._finish()
	check(g.gold==111 and not g.mine.any(func(c): return c.gilt and c.get("rainbow",false)), "Separate cards pay the same but cannot qualify")
	award("POT_OF_GOLD",false)

	table()
	g.spells = ["peek","tithe","ward","wane"]
	g.charges = {"peek":1,"tithe":1,"ward":1,"wane":1}
	g.pile = [g._card(7,0)]
	g.mine = [g._card(10,1),g._card(6,0),g._card(7,1)]
	g.theirs = [g._card(10,3),g._card(9,2)]
	for id in g.spells:
		g._cast(id)
		check(g.charges[id]==0, "Valid spell " + id)
	g._finish()
	check(g._my_total()==21 and g.last_how=="win", "Full Spellbook")
	award("FULL_SPELLBOOK")

	table(["moonhare"])
	g.moon_run = 3
	g._finish()
	award("HARE_RAISING", false)
	table(["echo","heron"])
	g.prism["heron"] = 1
	g._finish()
	award("BETTER_TOGETHER", false)
	table(["echo","bee"])
	g.bee_stacks = 7
	g.mine = [g._card(10,0),g._card(10,2)]
	g._finish()
	award("BETTER_TOGETHER", false)
	table(["echo","bee"])
	g._finish()
	award("BETTER_TOGETHER")
	table()
	g.mine = [g._card(10,0),g._card(4,1)]
	g.theirs = [g._card(10,1),g._card(7,2),g._card(6,1)]
	g._finish()
	award("HOLD_NERVE")
	table()
	g.mine = [g._card(10,0),g._card(5,1)]
	g.theirs = [g._card(10,1),g._card(7,2),g._card(6,1)]
	g._finish()
	award("HOLD_NERVE",false)
	table()
	g.spells = ["peek","ward","flip","swap"]
	g.charges = {"peek":2,"ward":1,"flip":2,"swap":1}
	g.pile = [g._card(7,0)]
	g.glam_extra = [g._card(7,2)]
	for id in ["peek","peek","flip","flip","ward","swap"]:
		g._cast(id)
	check(g.switch_pick and g.hand_awards.casts.size() == 3, "Duplicate, failed and unfinished casts")
	g._finish()
	award("FULL_SPELLBOOK",false)
	award("STEAL_SEVEN",false)
	award("BACK_UNDER",false)
	g._to_bet()
	check(g.hand_awards.is_empty(), "No cast spill into next deal")
	table()
	g.mine = [g._card(10,1),g._card(10,2),g._card(2,0)]
	g.charges = {"flip":1}
	g.spells = ["flip"]
	g._cast("flip")
	g._finish()
	check(g.last_how == "lose","Rescue followed by a loss")
	award("BACK_UNDER", false)
	table()
	g.mine = [g._card(10,0),g._card(10,1)]
	g.theirs = [g._card(10,1),g._card(9,2)]
	g.hand_awards = {"casts":{"x":true,"y":true}}
	g.split_done = [{"cards":[g._card(10,2),g._card(7,1)],"stake":1,"doubled":false,
		"awards":{"rescue":true, "seven":true, "casts":{"a":true,"b":true}}}]
	g._finish()
	award("BACK_UNDER",false)
	award("STEAL_SEVEN",false)
	award("FULL_SPELLBOOK",false)
	award("DOUBLE_TROUBLE",false)
	table()
	g.stake = 999
	g._finish()
	award("GRAND_GESTURE",false)
	table()
	g.gold_power = 6
	g._finish()
	award("GRAND_GESTURE")
	table()
	g.oath = 1
	g.round_no = 4
	g.boss = ""
	g.held = [{"id":"false_trail","dark":false}]
	g.ride_left = 2
	g._throw_trail(0)
	award("WRONG_WAY",false)
	# Exercise actual split transitions as well as synthetic settlement records.
	table()
	g.theirs = [g._card(10,1),g._card(7,3)]
	g.spells = ["flip"]
	g.charges = {"flip":1}
	g.pile = [g._card(9,2),g._card(10,3)]
	g._split()
	g.mine.append(g._card(2,0))
	g._cast("flip")
	check(g.hand_awards.get("rescue",false) and g._my_total()==18, "Flip on first split")
	g._stand()
	check(g.hand_awards.is_empty() and g.split_done.size()==1, "No inherited cast on second split")
	g._finish()
	award("BACK_UNDER")
	award("DOUBLE_TROUBLE")
	table()
	g.theirs = [g._card(10,1),g._card(7,3)]
	g.split_done = [{"cards":[g._card(10,2),g._card(9,1)],"stake":6,"doubled":false},
		{"cards":[g._card(10,2),g._card(6,1)],"stake":6,"doubled":false}]
	g._finish()
	award("DOUBLE_TROUBLE",false)
	table(["echo","squirrel"])
	g._enter_shop()
	award("BETTER_TOGETHER")
	table(["echo","squirrel"])
	g.gold=4
	g._enter_shop()
	award("BETTER_TOGETHER",false)
	table(["echo","hobgoblin"])
	g.wager_on="seven"
	g.wager_paid=g._wager_cost()
	g._wager_settle(true)
	award("BETTER_TOGETHER")
	table(["echo","heron"])
	g.hag_seat = 0
	g.hag_took = "echo"
	g.mine = [g._card(10,0),g._card(6,1)]
	g.theirs = [g._card(10,1),g._card(7,0),g._card(6,1)]
	g._finish()
	award("BETTER_TOGETHER",false)
	table(["echo","pixie"])
	g._begin_round()
	award("BETTER_TOGETHER")
	table(["echo","knocker"])
	g.deck[0].gilt=true
	g._enter_shop()
	award("BETTER_TOGETHER")
	table(["matchmaker"])
	g.phase="deal"
	g.mine=[g._card(12,1,true),g._card(13,3)]
	g._run("check")
	award("ROYAL_MATCH",false)
	table()
	g.spells=["swap"]
	g.charges={"swap":1}
	g.mine=[g._card(9,1),g._card(5,2),g._card(6,0)]
	g.glam_extra=[g._card(7,3)]
	g._cast("swap")
	check(g.switch_pick and g.hand_awards.is_empty(),"Target picker gives no credit")
	g.switch_take=1
	g._cast("swap")
	g._finish()
	award("STEAL_SEVEN")
	h.practice = true
	table()
	g._finish()
	check(h.achievements.earned.is_empty(), "No practice awards")
	check(seen.size()==20, "Every goal tested through play. Got %s" % [seen.keys()])
	h.free()

func _initialize() -> void:
	run_checks()
	print("Gameplay: ",seen.size()," unique live unlocks. ",n," checks, ",errors," failures.")
	quit(0 if errors==0 else 1)
