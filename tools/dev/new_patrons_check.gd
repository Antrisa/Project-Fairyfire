extends SceneTree
# Exercises the real market, hand settlement, snapshots and all 28 meals.
# Run with --headless --script res://tools/dev/new_patrons_check.gd
const Host := preload("res://scripts/host.gd")
const Game := preload("res://scripts/arcade_cards.gd")
const Feast := preload("res://scripts/patron_feast.gd")
var host
var g
var checks := 0
var errors := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(label)


func table(team: Array) -> void:
	host.best = {"cards_unlocked": Game.UNLOCKS.duplicate()}
	g = Game.new(host)
	g.rng.seed = 30751
	g._fresh_run()
	g.felt_at = Rect2(10, 29, 456, 319)
	g.phase = "turn"
	g.round_no = 3
	g.dealer = "sorrel"
	g.borrowed = []
	g.oath = 0
	g.stake = 6
	g.gold = 100
	g.dealer_stack = 400
	g.queen_full = 400
	g.mine = [g._card(10, 1), g._card(10, 2)]
	g.theirs = [g._card(10, 0), g._card(9, 2)]
	g.patrons = team.duplicate()


func feed(id: String) -> void:
	g.phase = "shop"
	var n: int = g.seats
	var i: int = g.patrons.find("mimic")
	g.press("seat/%d" % i)
	g.press("mimic_feed")
	check(Feast.previewing(g) and g.mimic_meal.is_empty() and g.seats == n, id + " preview")
	g.press("mimic_confirm")
	check(g.mimic_meal == id and g.seats == n - 1 and g.sell_what.is_empty(), id + " consumed")
	g.phase = "turn"


func fed(id: String) -> void:
	table(["mimic", id])
	feed(id)


func win(expected: int, label: String) -> void:
	var money: int = g.gold
	g._pay("win", "test", false, false)
	check(g.gold - money == expected, "%s expected +%d got +%d" % [label, expected, g.gold - money])
	g._tally_skip()


func original() -> void:
	table(["lonelyking"])
	win(30, "four empty seats")
	g.patrons.append("spider")
	win(24, "ordinary seat")
	g.dark.append("patron/spider")
	win(30, "dark seat")
	g.seats = 7
	win(42, "Crowded Table")
	g.hag_took = "lonelyking"
	g.hag_seat = 0
	win(6, "King held by Hag")
	table(["lonelyking","mimic","spider"])
	win(18, "before feeding")
	feed("spider")
	win(18, "consumed slot no longer counts as empty")
	g.phase = "shop"
	g.press("seat/1")
	g.press("sell")
	check(g.seats == 4 and g.patrons == ["lonelyking"] and g.mimic_meal == "", "selling does not refund a slot")
	win(24, "sold chest")
	for a in [12,13]:
		table(["matchmaker","harper","dragonfly","gancanagh"])
		g.mine = [g._card(a,0),g._card(25-a,1)]
		g.theirs = [g._card(1,2),g._card(7,3)]
		g.phase = "deal"
		g.wager_on = "natural"
		g.wager_paid = g._wager_cost()
		g._run("check")
		check(g.phase=="result" and g._my_total()==21 and g.last_how=="win", "Matchmaker preempts insurance")
		check(g.harp_stacks==1 and g.gold==100+72+84 and g.dealer_stack==316,"Matchmaker, wager, Harper, Dragonfly and Queen")
		g._tally_skip()
		g._to_bet()
		check(not g.royal_open, "royal resets")
	table(["matchmaker"])
	g.mine = [g._card(13,0),g._card(12,1,true)]
	check(not g._royal_pair(),"Shadow Queen")
	g.mine[1].neg=false
	g.split_done=[{"cards":g.mine}]
	check(not g._royal_pair(),"no natural on a split")
	g.split_done=[]
	g.theirs=[g._card(1,1),g._card(13,0)]
	g._run("check")
	check(g.last_how=="push" and g.gold==100, "both have 21")
	table(["matchmaker"])
	g.mine=[g._card(11,1),g._card(12,0)]
	g._run("check")
	check(g.phase=="turn" and g._my_total()==20,"Jack is no King")
	g.mine=[g._card(13,1),g._card(12,0)]
	check(g._my_total()==20,"Switch after the opening cannot make a natural")
	g.deck_id="moon"
	g._build_deck()
	check(not g._unowned().has("matchmaker"), "no Queen or King, no offer")


func smith() -> void:
	for how in ["win","push","lose"]:
		table(["goldsmith"])
		g.mine=[g._card(5,1),g._card(6,2)]
		g.deck=[g._card(10,3),g._card(10,3)]
		g.pile=g.deck.duplicate(true)
		g._double()
		check(g.doubled and g.double_draw == g.deck[1].id,"actual card drawn")
		g._settle(how,"test")
		check(g.deck[1].gilt==(how=="win") and not g.deck[0].gilt,"gilt identity "+how)
		if how=="win":
			check(g.gold==112,"gild only after payout")
	table(["goldsmith","wren"])
	g.mine=[g._card(10,1),g._card(10,2)]
	g.deck=[g._card(4,0)]
	g.pile=g.deck.duplicate(true)
	g._double()
	g.charges["trim"]=1
	g._cast("trim")
	g._finish()
	check(g.mine.size()==2 and g.deck[0].gilt, "gild the trimmed draw, not another card")
	table(["goldsmith"])
	g.mine=[g._card(5,1),g._card(5,2)]
	g.deck=[g._card(2,1),g._card(5,1),g._card(10,3),g._card(6,1)]
	g.pile=g.deck.duplicate(true)
	g._split()
	g._double()
	g._stand()
	g._double()
	g._finish()
	check(g.deck[2].gilt and not g.deck[0].gilt and not g.deck[1].gilt and not g.deck[3].gilt,"only the winning split's actual double")


func rats() -> void:
	table(["ratking"])
	for j in 7:
		g.wager_on = "seven"
		g.wager_paid = g._wager_cost()
		var gold: int = g.gold
		var purse: int = g.dealer_stack
		g._wager_settle(true)
		g._rat_collect()
		g._rat_collect()
		check(g.gold==gold+54,"side wager pays normally")
		check(g.dealer_stack==purse-[3,3,3,6,6,6,9][j] and g.rat_wins==j+1, "rat tier %d" % (j+1))
		g.wager_paid=g._wager_cost()
		g._wager_settle(false)
		check(g.rat_due==0 and g.rat_wins==j+1,"a miss keeps progress")
	table(["ratking"])
	g.wager_on="even"
	g.wager_paid=g._wager_cost()
	g._settle("push","test")
	check(g.rat_wins==1 and g.dealer_stack==397, "end wager with no main win")
	table(["ratking"])
	g.dealer="queen"
	g.round_no=11
	g.first_guard=true
	g.queen_full=101
	g.dealer_stack=101
	g.stake=175
	g.wager_on="seven"
	g.wager_paid=g._wager_cost()
	g.mine=[g._card(7,0),g._card(13,2)]
	g._wager_deal()
	g._settle("win","test")
	check(g.rat_wins==1 and g.dealer_stack==51,"wager respects Aurelith's first-deal cap")
	table(["ratking"])
	g.wager_on="seven"
	g.wager_paid=g._wager_cost()
	g.mine=[g._card(7,1),g._card(3,2)]
	g.split_done=[{"cards":[g._card(10,1),g._card(10,2)],"stake":6,"doubled":false}]
	g._wager_deal()
	g._finish()
	check(g.rat_wins==1 and g.dealer_stack==391, "one wager drain across split hands")



func menu() -> void:
	check(Game.PATRONS.size()==48 and Feast.MEALS.size()==28 and Game.ECHO_OK.size()==26, "roster sizes")
	for id in Game.PATRONS:
		var eligible: bool = Game.ECHO_OK.has(id) or id in ["moonhare","leprechaun"]
		check(eligible == Feast.MEALS.has(id), "target list "+id)
		table(["mimic",id])
		g.phase="shop"
		g.press("seat/0")
		g.press("mimic_confirm")
		check(g.seats==5 and g.patrons.size()==2,"no blind confirmation "+id)
		g.press("mimic_feed")
		check(Feast.previewing(g)==eligible, "eligibility "+id)
		g.press("market_cancel")
		g.press("mimic_confirm")
		check(g.seats==5 and g.patrons.size()==2, "cancel "+id)
		if not eligible:
			continue
		feed(id)
		check(g.patrons==["mimic"] and g._n(id)==2 and g._seats_for(id)==[0],"one seat, two effects "+id)
		check(not g._unowned().has(id), "exclude consumed target "+id)
		check(g._describe("patron/mimic")[2] == g._patron_text(Feast.MEALS[id]),"fed description "+id)
		g.hag_took="mimic"
		g.hag_seat=0
		check(not g.has(id),"Hag pauses "+id)
		g.hag_took=""
		g.hag_seat=-1
		g.phase="shop"
		g.patrons.append("spider")
		g.press("seat/0")
		g.press("mimic_feed")
		g.press("mimic_confirm")
		check(g.mimic_meal==id and g.seats==4,"one use only "+id)
	table(["mimic","spider"])
	g.phase="shop"
	g.dark.append("patron/spider")
	g.press("seat/0")
	g.press("mimic_feed")
	g.press("mimic_confirm")
	check(g.seats==5 and not g.has("moth") and g.patrons.size()==2, "no slotless meal")
	g.dark.clear()
	g.press("mimic_feed")
	g.patrons[1]="moth"
	g.press("mimic_confirm")
	check(g.mimic_meal=="" and g.seats==5, "cannot redirect a stale confirmation")
	table(["mimic"])
	g.phase="shop"
	g.press("seat/0")
	check(not Feast.ready(g), "right edge")
	table(["mimic","harper"])
	g.phase="pack"
	g.press("seat/0")
	g.press("mimic_feed")
	g.press("mimic_confirm")
	check(g.mimic_meal=="" and g.seats==5, "market only")


func powers() -> void:
	fed("magpie")
	g.mine.append(g._card(2,2,true))
	win(12, "Magpie")
	fed("hare")
	g.mine[0].suit=0
	win(12, "Spring Hare")
	fed("bee")
	g.stake=10
	g.bee_stacks=3
	win(15, "Summer Bee")
	check(g.bee_stacks==5,"Summer Bee preserves stacks")
	fed("cat")
	for i in 32:
		check(g._cat_tie(), "Cat Sith")
	fed("harper")
	g.harp_stacks=3
	g._pay("win","test",true,false)
	check(g.harp_stacks==5, "Harper preserves stacks")
	fed("moth")
	check(g._limit()==23,"Moth")
	fed("squirrel")
	g._enter_shop()
	check(g.gold==140,"Squirrel")
	fed("spider")
	check(g._uses("flip")==3,"Spider")
	fed("mouse")
	g.stake=100
	g._pay("lose","test",false,false)
	check(g.gold==20, "Mouse")
	fed("dragonfly")
	g.mine[1].rank=1
	win(36,"Dragonfly x6")
	check(g.mvp_gold.get("mimic",0)==30,"Mimic receives credit")
	for id in ["thorn","wisp","clurichaun"]:
		fed(id)
		win(24, id)
	fed("thorn")
	g._pay("lose","test",false,true)
	check(g.gold==76,"Thorn bust")
	fed("pixie")
	check(g._entry_gold(100)==106, "Pixie Thief")
	g._pay("lose","test",false,false)
	check(g.gold==92, "Pixie Thief loss")
	fed("redcap")
	g.stake=12
	g.doubled=true
	check(g._redcap_fee()==3,"Redcap fee")
	win(36,"Redcap x6 on original six")
	fed("hobgoblin")
	check(g._wager_cost()==12 and g._wager_pays("seven")==36,"Hobgoblin")
	fed("bowerbird")
	check(g._charm_slots()==4,"Bowerbird")
	table(["mimic","moonhare"])
	g.moon_run=2
	feed("moonhare")
	win(18,"Moon Hare previous streak")
	win(24,"Moon Hare next win")
	g._pay("lose","test",false,false)
	check(g.moon_run==0,"Moon Hare resets")
	fed("horn")
	g.rounds_done=2
	g.stake=10
	win(18,"Hunt Horn")
	table(["mimic","leprechaun"])
	g.lep_pot=10
	feed("leprechaun")
	g.stake=50
	win(50, "Leprechaun payout unchanged")
	check(g.lep_pot==20,"Leprechaun keeps pot plus 20 percent")
	g._enter_shop()
	check(g.lep_pot==24 and g._sell_price("mimic")==24,"Leprechaun interest")
	g.sell_what="seat/0"
	g._sell()
	check(g.gold==174 and g.lep_pot==0 and g.mimic_meal.is_empty(),"sell the bank")
	fed("leprechaun")
	g.gold=0
	g.lep_pot=35
	g._lep_cash_in()
	check(g.gold==35 and g.seats==4 and g.patrons.is_empty(),"pot rescue")
	fed("fetch")
	g.held=[{"id":"gilt","dark":false}]
	g._begin_round()
	check(g.held.size()==3 and g._spend_held(0) and g.gold==96,"Fetch")
	fed("gancanagh")
	g.mine[0].rank=12
	win(24,"Gancanagh")
	fed("salamander")
	g.mine=[g._card(7,1),g._card(7,2),g._card(7,3)]
	win(60,"Salamander triple")
	fed("heron")
	g.mine[0].rank=6
	win(24,"Grey Heron")
	fed("cusith")
	g.cu_ready=true
	win(24,"Cu Sith")
	fed("ghillie")
	g.mine=[g._card(4,0),g._card(4,1),g._card(4,2),g._card(4,3)]
	win(12,"Ghillie Dhu")
	fed("knocker")
	g.deck[0].gilt=true
	g.deck[1].gilt=true
	g._enter_shop()
	check(g.gold==106,"Knocker counts both new gilds and the original Summer 9")
	fed("hedgehog")
	g._open_pack("mega_patron")
	check(g.pack_left==4,"Hedgehog")


func persistence() -> void:
	table(["ratking","mimic","spider","lonelyking"])
	g.rat_wins=5
	feed("spider")
	g.phase="shop"
	var original_save: Dictionary = g._snapshot("shop")
	host.best["glimmerjack_market"]=original_save
	g=Game.new(host)
	check(g.phase=="shop" and g._uses("flip")==3 and g.rat_wins==5 and g.seats==4 and g.mimic_meal=="spider","market save")
	g._to_bet()
	host.best["glimmerjack_market"]=g.hand_save
	g=Game.new(host)
	check(g.phase=="bet" and g._uses("flip")==3 and g.rat_wins==5 and g.seats==4,"hand save")
	original_save.erase("rat_wins")
	original_save.erase("mimic_meal")
	original_save.patrons=["harper"]
	original_save.seats=5
	host.best["glimmerjack_market"]=original_save
	g=Game.new(host)
	check(g.phase=="shop" and g.patrons==["harper"] and g.rat_wins==0 and g.mimic_meal=="","pre-update checkpoint")
	g._fresh_run()
	check(g.seats==5 and g.mimic_meal=="" and g.rat_wins==0,"new run resets")


func edge_cases() -> void:
	# Opening the deck, dragging a card, or buying another offer must never
	# commit a choice that the player can no longer see.
	table(["mimic", "spider", "dragonfly"])
	g.phase = "shop"
	g.press("seat/0")
	g.press("mimic_feed")
	g.deck_view = true
	g.press("mimic_confirm")
	check(g.mimic_meal.is_empty() and g.seats == 5, "No feed through deck inspection")
	g.deck_view = false
	g.press("mimic_feed")
	# The headless harness has no draw pass to fill the row hitboxes.
	g.seat_row = g._seat_rect(0).merge(g._seat_rect(2))
	for i in g.patrons.size():
		g.seat_xs.append(g._seat_rect(i).position.x)
	g.drop("seat/1", g._seat_rect(2).get_center())
	check(g.patrons[1] == "dragonfly", "Reordered the right-hand seat")
	g.press("mimic_confirm")
	check(g.seats == 5 and g.mimic_preview.is_empty(), "Moving the meal invalidates confirmation")
	table(["mimic", "dragonfly"])
	g.rounds_done = 4
	g.rented = [["patron", "dragonfly", 3], ["patron", "mimic", 4]]
	feed("dragonfly")
	check(g._rent_left("patron", "dragonfly") == -1, "Devoured target leaves rental ledger")
	check(g._rent_left("patron", "mimic") == 2, "Eating leaves Mimic rental timer intact")
	g.rounds_done = 5
	g._rentals_leave()
	check(g.has("dragonfly") and g.mimic_meal == "dragonfly", "Meal survives its former rental")
	g.rounds_done = 6
	g._rentals_leave()
	check(not g.has("dragonfly") and g.mimic_meal == "" and g.seats == 4, "Broken chest keeps the lost seat gone")
	table(["echo", "mimic", "leprechaun"])
	g.lep_pot = 6
	feed("leprechaun")
	check(g._n("leprechaun") == 2 and g._echo_target(0) == "mimic", "No double-dipping with Echo Bell")
	g.trash_at = Rect2(20, 22, 24, 25)
	g.drop("seat/1", g.trash_at.get_center())
	check(g.gold == 100 and g.lep_pot == 0 and g.mimic_meal == "" and g.seats == 4, "Discarding a full pot pays nothing")
	table(["mimic","harper"])
	g.prism = {"harper":1}
	feed("harper")
	check(g.prism == {"mimic":1}, "Rainbow seal transfers")
	win(9,"Rainbow seal applies once")
	g.phase = "shop"
	var offer := {"kind":"patron","id":"harper","price":6,"sold":false}
	check(not g._can_buy(offer), "An eaten Patron cannot be bought twice")
	g.press("seat/0")
	g.press("sell")
	check(g._can_buy(offer) and g.seats == 4 and g.prism.is_empty(), "Sold Mimic releases the target, never the slot")
	table(["ratking"])
	g.rat_wins = 6
	g.phase = "shop"
	g.next_dealer = "piper"
	check(g._rat_damage() == g._next_low_bet() * 3, "Rat King quotes next table in the shop")
	g.press("seat/0")
	g.press("sell")
	check(g.rat_wins == 0, "Selling the last Rat King resets wager progress")
	table(["goldsmith"])
	g.double_draw = g.deck[0].id
	g.doubled = true
	g.pile = g.deck.duplicate(true)
	g._smith_gild()
	check(g.pile[0].gilt and g.deck[0].gilt, "A returned card gets the same gilt as its original")
	g._smith_gild()
	check(g.deck.filter(func(c): return c.gilt).size() == 2, "Gilding is idempotent")
	g.double_draw = -4000
	g._smith_gild()
	check(g.deck.filter(func(c): return c.gilt).size() == 2, "No substitution for a missing card")
	table(["mimic", "moonhare", "goldsmith", "ratking"])
	g.moon_run = 6
	g.rat_wins = 5
	feed("moonhare")
	g.phase = "shop"
	# Exercise serialized data, including all optional additions, not just a
	# second reference to the same Dictionary.
	host.best["glimmerjack_market"] = bytes_to_var(var_to_bytes(g._snapshot("shop")))
	g = Game.new(host)
	check(g._n("moonhare") == 2 and g._run_multiplier("moonhare") == 7.0 and g.rat_wins == 5, "Streak and wager save")
	for id in Feast.MEALS:
		fed(id)
		g.phase = "shop"
		host.best["glimmerjack_market"] = bytes_to_var(var_to_bytes(g._snapshot("shop")))
		g = Game.new(host)
		check(g.seats == 4 and g.mimic_meal == id and g.has(id), "Meal after load " + id)
		check(g._describe("patron/mimic")[2] == g._patron_text(Feast.MEALS[id]), "Inspector after load " + id)



func _initialize() -> void:
	host=Host.new()
	host.touch=false
	original()
	smith()
	rats()
	menu()
	powers()
	persistence()
	edge_cases()
	g=null
	host.free()
	print("New Patrons ",checks," checks, ",errors," failures")
	quit(int(errors>0))
