extends "res://tools/dev/balance_check.gd"
# godot --headless --audio-driver Dummy --script res://tools/dev/trick_cards_check.gd
const Faces = preload("res://scripts/trick_faces.gd")
const Hint = preload("res://scripts/name_hint.gd")
const Words = preload("res://scripts/words.gd")


func _dice_art() -> void:
	for side in 2:
		for roll in range(1, 7):
			var dots: Array[Vector2] = []
			for i in Faces.PIPS[roll]:
				var p := Faces.pip_origin(side, i)
				for q in dots:
					var distance := (p - q).abs()
					_check(maxf(distance.x, distance.y) >= Faces.PIP_SIZE + 0.5, "Ivory gap at 2×")
				for x in range(floori(p.x), ceili(p.x + Faces.PIP_SIZE)):
					_check(p.y + Faces.PIP_SIZE <= Faces.Burn.height_at(x, Faces.Burn.LAST), "Pip above Ember edge")
				dots.append(p)
			_check(dots.size() == roll, "One mark per point")
			if roll == 3:
				_check(dots[1] == (dots[0] + dots[2]) * 0.5, "Three spaced evenly")
				_check((dots[2] - dots[0]).abs() == Vector2(4, 4), "Three on a diagonal")


func _readouts() -> void:
	_table()
	_check(Faces.ATLAS.get_size() == Vector2(120, 84), "Four card faces and their Shadow row")
	_check(Faces.kind(g._card(4, 0)) == -1, "Number cards retain their art")
	_check(Faces.kind(g._card(13, 0)) == -1, "Court cards retain their art")
	_check(Faces.kind(g._card(1, 0, false, true)) == -1, "A plain wild does not promise a multiplier")
	var state: int = g.rng.state
	for neg in [false, true]:
		var die: Dictionary = g._card(4, 0, neg)
		die.die = true
		_check(Faces.kind(die) == Faces.DIE and Faces.value(die, Faces.DIE) == "?", "Unrolled")
		for a in range(1, 7):
			for b in range(1, 7):
				die.erase("pick")
				die.d1 = a
				die.d2 = b
				_check(Faces.value(die, Faces.DIE) == "%d  %d" % [a, b], "Both dice before choosing")
				for pick in [a, b, a + b]:
					die.pick = pick
					_check(Faces.value(die, Faces.DIE) == str(pick), "Chosen value")
					_check(g.total([die]) == (-pick if neg else pick), "Die total")
		for opts in [[2, 4, 6], [3, 5, 7]]:
			var card: Dictionary = g._card(6, 3, neg)
			card.opts = opts
			var face := Faces.kind(card)
			_check(face == (Faces.EVEN if opts[0] == 2 else Faces.ODD), "Parity")
			_check(Faces.value(card, face) == "%d %d %d" % opts, "Offer every choice")
			for pick in opts:
				card.pick = pick
				_check(Faces.value(card, face) == str(pick), "Parity pick")
				_check(g.total([card]) == (-pick if neg else pick), "Parity total")
	_check(g.rng.state == state, "Artwork never rerolls")


func _parity_charms() -> void:
	for id in ["even", "odd"]:
		var opts := [2, 4, 6] if id == "even" else [3, 5, 7]
		var kind := Faces.EVEN if id == "even" else Faces.ODD
		_table()
		var offer := "charm/" + str(id)
		_check(offer in Game.MarketCards.CHARM_STRIPS, "Authored focus motion for " + offer)
		for prefix in ["charm_icons/", "tiles/charm_", "shop_motion/charm_"]:
			var art: Texture2D = g.market._texture(g, prefix + id)
			var size := Vector2(28, 28) if prefix == "charm_icons/" else Vector2(118, 928 if prefix == "shop_motion/charm_" else 58)
			_check(art != null and art.get_size() == size, prefix + id)
		for dark in [false, true]:
			for choice in 3:
				_table()
				var c: Dictionary = g._card(9, 0)
				g.mine = [c, g._card(2, 1)]
				g.held = [{"id": id, "dark": dark}]
				g._held_press(0)
				_check(g.armed == 0, "Armed " + offer)
				g._held_on_card(0)
				_check(g.held.is_empty() and g.armed == -1, "Single use")
				_check(Faces.kind(c) == kind and c.get("opts", []) == opts, "Matching card and values")
				_check(g.dice_wait == [c] and g.dice_sel.size() == 3, "Offer all three values")
				g.dice_sel[choice] = true
				g._dice_confirm()
				_check(g.dice_wait.is_empty() and Faces.value(c, kind) == str(opts[choice]), "Confirmed choice")
				_check(g.total(g.mine) == opts[choice] + 2, "Hand reflects the displayed value")


func _lesson() -> void:
	_table()
	var c: Dictionary = g._name_card()
	_check(Faces.kind(c) == Faces.NAME and Faces.value(c, Faces.NAME) == "×3", "Your name portrait")
	var hint = g.name_hint
	g.clock = 4.0
	g.said_t = 0
	g.mine = [c]
	g.born[c.id] = g.clock
	hint.observe(g, c)
	_check(not hint.ready(g), "Wait while sliding")
	g.clock += 1
	g.theirs = [g._card(4, 2), c]
	g.hidden = false
	g.mine = []
	g.flip_at = g.clock
	hint.observe(g, c)
	_check(not hint.ready(g), "Wait for the turn")
	g.clock += 1
	hint.observe(g, c)
	_check(hint.ready(g), "Face-up name")
	for phase in ["title", "decks", "bet", "deal", "shop", "pack", "over", "won"]:
		g.phase = phase
		_check(not hint.ready(g), "Suppress on " + phase)
	g.phase = "turn"
	for flag in ["deck_view", "preview_boot", "switch_pick"]:
		g.set(flag, true)
		_check(not hint.ready(g), "Suppress on " + flag)
		g.set(flag, false)
	g.dice_wait = [{}]
	_check(not hint.ready(g), "No overlapping dice dialog")
	g.dice_wait.clear()
	host.touch_reading = true
	_check(not hint.ready(g), "No overlapping touch description")
	host.touch_reading = false
	host.touch_armed = "cast/peek"
	_check(not hint.ready(g), "No overlapping touch confirmation")
	host.touch_armed = ""
	hint.tick(g, 4.0)
	_check(not host.best.has(Hint.KEY), "Concealed time never spends the tip")
	hint.showing = true
	hint.tick(g, 0.1)
	_check(not host.best.has(Hint.KEY), "A flash does not spend the tip")
	hint.showing = true
	hint.tick(g, 0.8)
	_check(host.best.has(Hint.KEY) and hint.ready(g), "Remember once read, keep current tip open")
	hint.showing = true
	hint.tick(g, Hint.DURATION)
	_check(not hint.ready(g), "Dismiss after reading time")
	var later := Hint.new()
	later.observe(g, c)
	_check(not later.ready(g), "Another run on the same profile")
	for language in Words.CODES:
		Words.choose(language)
		var text: String = g._card_tip(c)
		_check(text.count(Words.t("Your name")) == 1, "No repeated title in " + language)
		_check(text.contains(Hint.wild()) and text.contains(Hint.bonus()), "Same rule on inspection")
	Words.choose("en")


func _rules() -> void:
	_table()
	var c: Dictionary = g._name_card()
	for n in range(1, 12):
		var hand := [g._card(10, 1), c]
		if n < 11:
			hand.append(g._card(11 - n, 0))
		_check(g.total(hand) == 21, "Wild value " + str(n))
	for holder in ["player", "dealer", "plain"]:
		_table()
		var wild: Dictionary = g._card(1, 0, false, true)
		g.mine = [g._card(8, 2), c if holder == "player" else wild]
		g.theirs = [g._card(7, 3), c if holder == "dealer" else wild]
		var gold: int = g.gold
		g._pay("win", "test", false, false)
		_check(g.gold - gold == g.stake * (3 if holder == "player" else 1), "Win multiplier for " + holder)


func _initialize() -> void:
	host = Host.new()
	_dice_art()
	_readouts()
	_parity_charms()
	_lesson()
	_rules()
	g = null
	host.free()
	print("Trick cards and Your name ", checks, " checks. ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
