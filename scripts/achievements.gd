extends RefCounted
## Achievement evidence stays separate from the table snapshot. Only settled
## events survive restarting a deal. Existing records are imported once.
const Catalog = preload("res://scripts/achievement_catalog.gd")
var sync := preload("res://scripts/achievement_sync.gd").new()
var earned := {}
var decks := {}
var account := ""
var enabled := false

func bind(g) -> void:
	enabled = not g.host.practice
	if not enabled:
		earned = {}
		decks = {}
		return
	var save: Dictionary = g.host.best
	if not save.get("achievements") is Dictionary:
		save.achievements = {}
	var data: Dictionary = save.achievements
	# A first Steam launch claims the local profile. Never give a second
	# signed-in user the first player's history on a shared computer.
	if account != "" and not data.has("owner"):
		data.owner = account
	var primary: bool = account == "" or data.get("owner", account) == account
	if not primary:
		if not data.get(account) is Dictionary:
			data[account] = {}
		data = data[account]
	if not data.get("earned") is Dictionary:
		data.earned = {}
	if not data.get("decks") is Dictionary:
		data.decks = {}
	earned = data.earned
	decks = data.decks
	sync.earned = earned
	sync.changed()
	if primary and not data.get("imported", false):
		_import_history(g)
		data.imported = true

func give(id: String) -> void:
	if enabled and Catalog.GOALS.has(id) and not earned.has(id):
		earned[id] = true
		sync.changed()

func _import_history(g) -> void:
	var save: Dictionary = g.host.best
	var stats: Dictionary = save.get("cards_stats", {})
	var top := -1
	for id in g.DECKS:
		if int(save.get("cards_won_" + id, 0)) > 0:
			deck_won(id)
			top = maxi(top, g._oath_won(id))
	if int(stats.get("wins", 0)) > 0: give("GJ_FIRST_GOLD")
	if int(save.get("minus21", 0)) > 0: give("GJ_TABLE_TURNS")
	if g._wins() > 0: give("GJ_NAME_RECLAIMED")
	if save.get("cards_unlocked", {}).has("patron/heron"): give("GJ_HOLD_NERVE")
	if top >= 1: hunt_won(top)
	free_clear(int(stats.get("free_play", 0)))
	payout(int(stats.get("payout", 0)), int(stats.get("payout_power", 0)))

func deck_won(id: String) -> void:
	if not enabled:
		return
	decks[id] = true
	if decks.size() >= 3: give("GJ_THREE_OF_A_KIND")

func hunt_won(oath: int) -> void:
	give("GJ_OUTRUN_HUNT")
	if oath >= 6: give("GJ_OATHKEEPER")

func free_clear(depth: int) -> void:
	if depth >= 4: give("GJ_AFTER_HOURS")
	if depth >= 8: give("GJ_HOUSE_FOLDS")

func payout(amount: int, power: int) -> void:
	if amount > 0 and (amount >= 1000 or (power > 0 and str(amount).length() + power >= 4)):
		give("GJ_GRAND_GESTURE")

func cast(g, hand: Dictionary, id: String, over: bool) -> void:
	if not hand.has("casts"):
		hand.casts = {}
	hand.casts[id] = true
	if id == "flip" and over and g._my_total() <= g._limit():
		hand.rescue = true
	if id == "swap" and int(g.mine[-1].rank) == 7 and not g.mine[-1].star and g._my_total() == 21:
		hand.seven = true

func win(g, hand: Dictionary, why: String) -> void:
	give("GJ_FIRST_GOLD")
	if g._my_total() <= 14: give("GJ_HOLD_NERVE")
	if why == g.MINUS_21: give("GJ_TABLE_TURNS")
	if hand.get("rescue", false): give("GJ_BACK_UNDER")
	if hand.get("seven", false): give("GJ_STEAL_SEVEN")
	if hand.get("casts", {}).size() >= 4: give("GJ_FULL_SPELLBOOK")
	for c in g.mine:
		if c.get("gilt", false) and c.get("rainbow", false):
			give("GJ_POT_OF_GOLD")

# Only actual positive payout steps count. A seal on a Patron and a
# previously accumulated stack are independent of what the Bell copied.
func bonus(g, who: String, step: Dictionary = {}) -> void:
	if earned.has("GJ_BETTER_TOGETHER") or step.get("seal_bonus", false):
		return
	if who in ["harper", "bee"] and not step.get("grew", false):
		return
	if who not in g.ECHO_OK or not g.patrons.has("echo"):
		return
	for i in g._seats_for(who):
		if g.patrons[i] == "echo" and int(step.get("seat", i)) == i:
			give("GJ_BETTER_TOGETHER")
			return
