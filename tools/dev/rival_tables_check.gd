extends SceneTree
## Run with --script res://tools/dev/rival_tables_check.gd. No user profile or window.
const Host := preload("res://scripts/host.gd")
const Game := preload("res://scripts/arcade_cards.gd")
const Record := preload("res://scripts/run_record.gd")
const IDS := ["selkie", "lamplighter"]
var host
var g
var failed := false
var checks := 0


func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failed = true
		push_error(why)


func seat(id: String, oath := 0) -> void:
	host.best = {"cards_unlocked": Game.UNLOCKS.duplicate(), "cards_first_hand": true}
	g = Game.new(host)
	g.rng.seed = 5004
	g._fresh_run()
	g.felt_at = Rect2(10, 29, 456, 319)
	g.oath = oath
	g.round_no = 2
	g.rounds_done = 1
	g.next_dealer = id
	g.gold = 100
	g._begin_round()
	check(g.dealer == id and g.phase == "bet", "Reserved seat " + id)


func open(id: String, up := 7, hole := 9, tide := 5, pair := false) -> void:
	seat(id)
	g._bet(0)
	# The production deal queue draws from the backs of these arrays.
	for r in [2, 2, 2, 2, 2, 4 if pair else 5, 4]:
		g.pile.append(g._card(r, 0))
	for r in [2, tide, hole, up]:
		g.house.append(g._card(r, 1))
	while not g.queue.is_empty() and g.phase == "deal":
		g._run(g.queue.pop_front()[1])
	check(g.phase in ["turn", "insure", "result"], "Deal completed")
	check(g.mine.size() == 2 and g.theirs.size() == 2, "No extra opening card")


func routes() -> void:
	seat("selkie")
	check(g._regulars().size() == 13 and Game.DEALERS.size() == 23, "13 regulars and 23 distinct dealers")
	var seen := {}
	var hunt := {}
	var free := {}
	for i in 512:
		g.oath = 0
		g.house_broken = false
		g.dealers_met = []
		var first := []
		for table in range(2, 11):
			var who: String = g._choose_dealer(table)
			check(not who in g.dealers_met, "Duplicate seat at table %d" % table)
			g.dealers_met.append(who)
			if table < 5:
				first.append(who)
			else:
				check(who not in IDS, "Tier one rival displaced a later dealer")
		first.sort()
		seen[str(first)] = true
		g.dealers_met.clear()
		g.oath = 1
		hunt[g._choose_dealer(2)] = true
		check(g._choose_dealer(3) in Game.MID_BOSSES and g._choose_dealer(6) in Game.MID_BOSSES, "Both minibosses intact")
		g.house_broken = true
		free[g._choose_dealer(10)] = true
	check(seen.size() == 10, "All ten early trios")
	check(hunt.size() == 5 and free.size() == 13, "All early Hunt and Free Play seats")
	for id in IDS:
		check(hunt.has(id) and free.has(id) and not Game.TRICK_SHORT.has(id), "Only the actual dealer lends a card or lights lamps")
		check(Game.TALK.has(id) and Game.TALK_HUNT_EXTRA.has(id) and Game.TALK_OUTLAST.has(id) and Record.LINES.has(id), "All dialogue paths")
		check(g._sheet(id) != null and g._stage(id).get("table") != null and g._stage(id).get("amb") != null, "Art and native sheet for " + id)
		check(Game.RivalTables.symbol(id) != null and Game.AF_CAST.find(id) >= 0, "Sigil and farewell")
		for mode in [0, 1]:
			seat(id, mode)
			host.best["glimmerjack_market"] = g._snapshot("bet")
			g = Game.new(host)
			check(g.dealer == id and g.phase == "bet" and g.oath == mode, "Seat survives checkpoint")
			check(g.rivals.hits == 0 and g.rivals.tide_id == -1, "No stale state after restore")


func tide() -> void:
	open("selkie")
	var next: int = g.house.back().id
	var own: int = g.pile.back().id
	var count: int = g.house.size()
	var deck_size: int = g.deck.size()
	check(g.rivals.tide_id == next and g.rivals.available(g), "Actual next card in the house shoe")
	g.charges.peek = 1
	g._cast("peek")
	g.fortuned = true
	g._hit()
	check(g.mine.back().id == next and g._my_total() == 14, "Hit takes the exact card once")
	check(g.house.size() == count - 1 and not g.rivals.available(g), "Only one card leaves the house")
	check(g.peeked and g.fortuned and g.pile.back().id == own, "Preserve Peek, Fortune and player's shoe")
	check(g._twin(g.mine.back()) == null and g.deck.size() == deck_size, "House card never added to deck")
	check(g._slide(g.mine.back(), Vector2.ZERO).distance_to(Game.RivalTables.card_center(g.felt_at)) < 38, "Slide starts at the offered card")
	g._hit()
	check(not g.peeked and not g.fortuned and g.house.size() == count - 1, "Second hit draws normally")
	g._to_bet()
	check(g.rivals.tide_id == -1, "No ghost offer at next bet")
	open("selkie", 7, 9, 4)
	next = g.house.back().id
	g._stand()
	for action in ["reveal", "callout", "step", "draw"]:
		g._run(action)
	check(g.theirs.back().id == next and g.total(g.theirs) == 20 and not g.rivals.available(g), "Dealer takes declined card")
	open("selkie", 10, 8, 10)
	next = g.house.back().id
	g._stand()
	g._run("reveal")
	g._run("step")
	check(g.queue.back()[1] != "draw" and g.house.back().id == next, "No forced draw on 18")
	g.nudged = true
	g._run("step")
	check(g.queue.back()[1] == "draw" and g.house.back().rank <= 6 and not g.rivals.available(g), "Nudge keeps its low-card guarantee")
	g._run("draw")
	check(g.theirs.size() == 3 and g.house.back().id == next, "Nudge left the high tide card on the shoe")
	check(not g.rivals.available(g), "Nudge must not show a second tide card alongside the third card")
	open("selkie", 1, 7)
	check(g.phase == "insure" and not g.rivals.available(g), "No leak during insurance")
	g._insure(false)
	check(g.phase == "turn" and g.rivals.available(g), "Offer after insurance")
	open("selkie", 1, 10)
	g._insure(true)
	check(g.phase != "turn" and g.rivals.tide_id == -1, "Natural ends the hand before a reveal")
	open("selkie")
	g.borrowed = ["winter_king"]
	g.actions = 0
	g._hit()
	check(g.rivals.available(g) and g.mine.size() == 2, "Denied Hit never takes the card")
	g.actions = 1
	g._hit()
	check(g.actions == 0 and not g.rivals.available(g), "One successful Hit costs one action")


func lamps() -> void:
	open("lamplighter")
	check(g._dealer_limit() == 23 and g._limit() == 21, "Only the dealer starts at 23")
	for cap in [22, 21, 21]:
		g._hit()
		check(g._dealer_limit() == cap and g._show_limits(), "Visible limit at %d" % cap)
		check(g._limit() == 21 and g.mine.back().rank == 2, "Hit still draws from player shoe")
	check(g.rivals.hits == 2, "Only two lamps")
	g._to_bet()
	check(g._dealer_limit() == 23, "Relight on new deal")
	open("lamplighter")
	g.borrowed = ["moth_queen"]
	g.theirs[1].hk = "flame"
	check(g._dealer_limit() == 25 and g._dealer_limit(true) == 24, "No face-down Flame leak")
	var note: String = g._limit_note(24, true)
	check("2 (Lamps)" in note and not "FLAME" in note, "Explain visible lamps separately from Flames")
	g._hit()
	g._hit()
	check(g._dealer_limit() == 23 and g._dealer_limit(true) == 22, "Other modifiers remain in force")
	g.hidden = false
	g.clock += 5.0
	check("FLAME" in g._limit_note(g._dealer_limit(true), true), "Flame after reveal")
	open("lamplighter")
	g.theirs = [g._card(8,0),g._card(8,1),g._card(7,3)]
	check(g._outcome()[0] == "lose", "23 is legal with two lamps")
	g._hit()
	check(g._outcome()[0] == "win", "23 busts with only one lamp")
	g.theirs[2].rank = 6
	check(g._outcome()[0] == "lose", "22 is still legal")
	g._hit()
	check(g._outcome()[0] == "win", "22 busts in the dark")


func special() -> void:
	for id in IDS:
		open(id)
		var top: int = g.pile.back().id
		g._double()
		check(g.doubled and g.mine.back().id == top, "Double uses own shoe")
		g._hit()
		check(g.rivals.hits == 0 and g.rivals.available(g) == (id == "selkie"), "Double and denied Hit are not manual Hits")
		open(id)
		g.charges.redraw = 1
		top = g.pile.back().id
		g._cast("redraw")
		check(g.mine.back().id == top and g.rivals.hits == 0 and g.rivals.available(g) == (id == "selkie"), "Redraw leaves lamps and offer alone")
		open(id, 7, 9, 3, true)
		g._split()
		check(g.split_wait.size() == 1 and g.rivals.hits == 0 and g.rivals.available(g) == (id == "selkie"), "First replacement card is automatic")
		g._hit()
		g._stand()
		check(g.split_done.size() == 1 and not g.rivals.available(g) and g.rivals.hits == int(id == "lamplighter"), "Share the offer and lights across hands")
		top = g.pile.back().id
		g._hit()
		check(g.mine.back().id == top and g._dealer_limit() == 21, "No duplicate offer or relighting")
		open(id,7,9,3,true)
		g._split()
		g._stand()
		g._hit()
		check(g.mine.back().rank == (3 if id == "selkie" else 2) and g._dealer_limit() == (22 if id == "lamplighter" else 21), "First manual Hit can be on the second hand")
		g._fresh_run()
		check(g.rivals.tide_id == -1 and g.rivals.hits == 0, "New run resets both powers")


func acting() -> void:
	for id in IDS:
		open(id)
		g.clock = 25.0
		g.said_t = 0.0
		g.hidden = false
		g.theirs = [g._card(10, 2), g._card(1, 3)]
		g.house = [g._card(3, 1), g._card(2, 0)]
		g._reaction("lose")
		check(g.sheet_clip == "victory", id + " celebrates a dealt 21")
		g.theirs = [g._card(10, 0), g._card(9, 1)]
		g.house = [g._card(10, 1), g._card(1, 2)]
		g._reaction("lose")
		check(g.sheet_clip == "happy", id + " ignores a 21 in the unused shoe")
		for event in Game.SHEET_EVENT:
			g._reaction(event)
			check(g.sheet_clip == Game.SHEET_EVENT[event], id + " plays " + event)
		var data: Dictionary = g._sheet_info()
		var atlas: Texture2D = g._sheet(id)
		for clip in ["idle", "happy", "sad", "angry", "laughing", "fidget", "talking", "victory"]:
			check(data.clips.has(clip), id + " has " + clip)
			var rec: Array = data.clips[clip]
			g.said_t = 4.0 if clip == "talking" else 0.0
			g._sheet_play(clip)
			var ms := 0.0
			for i in rec[2].size():
				var delta := float(rec[2][i])
				g.clock = g.sheet_at + ms + delta * 0.5
				var at: Vector2i = g._sheet_cell()
				check(at == Vector2i(i, rec[0]), id + " cell " + clip + " " + str(i))
				check((at.x+1) * data.cell[0] <= atlas.get_width() and (at.y+1) * data.cell[1] <= atlas.get_height(), "Within atlas")
				ms += delta
			g.clock = g.sheet_at + ms + 0.005
			var expect: int = rec[0] if rec[1] else 0
			check(g._sheet_cell() == Vector2i(0, expect), id + " returns cleanly " + clip)
		g.said_t = 0.0
		check(g._sheet_cell() == Vector2i.ZERO, id + " rests")
		g.said_t = 2.0
		check(g._sheet_cell() == Vector2i(0, 6), id + " begins dialogue")
		g._reaction("bust")
		g.clock += g._sheet_len("laughing") + 0.01
		check(g._sheet_cell() == Vector2i(0, 6), id + " resumes speech after laughing")
		g.said_t = 0.0
		check(g._sheet_cell() == Vector2i.ZERO, id + " returns to idle after speech")


# The label and cards must both clear the interactive shoe and the chip rack.
# Test their actual measured widths, including a hidden and a negative total.
func check_clearance(language: String, count: int) -> void:
	var left: float = g._hand_x0(count, true)
	var step: float = g._card_step(count, true)
	var right: float = left + (count - 1) * step + g._play_size(true).x
	var shoe: float = g._shoe_left()
	var chips: float = g.felt_at.position.x + g._rack_x() + 25.0
	var cap: int = g._dealer_limit(true)
	var context := "%s / %s / %d cards / cap %d" % [language, g.dealer, count, cap]
	check(step > 0.0 and left >= chips + 8.0, "Chip clearance " + context)
	for value in ["?", "9", "21", "24", "-21", "107"]:
		var w: float = g._score_width(value, cap, "strong")
		var tag: float = g._dealer_tag_x(left, right, w)
		var note: String = context + " / total " + value
		check(maxf(right, tag + w) <= shoe - 8.9, "Shoe clearance " + note)
		check(tag >= chips + 8.0, "Score hits chips " + note)
		check(tag + w <= left - 5.9 or tag >= right + 5.9, "Score hits cards " + note)
		if count == 2 and g.dealer == "selkie":
			var tide: float = Game.RivalTables.card_center(g.felt_at).x
			check(left >= tide + 29 and tag >= right + 5.9, "Tide clearance " + note)


func dealer_rows(language: String) -> void:
	for id in ["moth_queen", "lamplighter", "selkie", "piper"]:
		g.dealer = id
		g.rivals.reset()
		for count in [2, 3, 4, 5, 6, 7, 8, 9, 10, 12, 16, 20]:
			g.theirs.clear()
			for i in count:
				g.theirs.append(g._card(1 + i % 3, i % 4))
			for hits in 3:
				g.rivals.hits = hits
				for extra in [true, false]:
					g.patrons = ["kelpie"] if extra else []
					check_clearance(language, count)


func layout() -> void:
	seat("lamplighter")
	g.phase = "result"
	g.hidden = false
	host.touch = true
	for language in ["en", "es", "zh", "ko"]:
		host.Words.choose(language)
		host.mobile_type = host.MobileType.new()
		dealer_rows(language)
	host.Words.choose("en")


func _initialize() -> void:
	seed(73146)
	host = Host.new()
	host.touch = true
	routes()
	tide()
	lamps()
	special()
	acting()
	layout()
	g = null
	host.free()
	print("Rival tables: ", "FAIL" if failed else "PASS", " (", checks, ")")
	quit(1 if failed else 0)
