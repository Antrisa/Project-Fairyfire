extends "res://tools/dev/balance_check.gd"
# godot --headless --audio-driver Dummy --script res://tools/dev/card_effects_check.gd
const Effects := preload("res://scripts/card_effects.gd")
const Finishes := preload("res://scripts/card_finishes.gd")
const Burn := preload("res://scripts/ember_burn.gd")
const Menu := preload("res://scripts/menus.gd")


func _new_table(team := []) -> void:
	_table(team)
	host.game = g
	g.stake = 8
	g.pile = g.deck.duplicate(true)


func _physical(kind := "", sealed := false, rank := 10) -> Dictionary:
	var card: Dictionary = g._card(rank, 1)
	Effects.apply(card, kind)
	if sealed: card.rainbow = true
	g.deck.append(card)
	g.pile.append(card.duplicate(true))
	g.mine[0] = card.duplicate(true)
	return card


func _once(kind: String) -> Dictionary:
	return {"id":kind, "dark":false}


func _ids(cards: Array) -> Array:
	return cards.map(func(c): return int(c.id))


func _verify_one(c: Dictionary, kind: String, seal: bool) -> bool:
	var active: Array = Effects.FINISHES.filter(func(id): return Effects.active(c, id))
	return active == [kind] and bool(c.get("rainbow",false)) == seal and c.has("gilt")


func _choices() -> void:
	for old: String in Effects.FINISHES:
		for new_kind: String in Effects.FINISHES:
			for seal in [false, true]:
				_new_table(["fetch"])
				var c := _physical(old, seal)
				var original := c.duplicate(true)
				g.held = [_once(new_kind)]
				g._held_press(0)
				g._held_on_card(0)
				var desc: String = "%s -> %s, seal %s" % [old,new_kind,str(seal)]
				_check(g.held.size()==1 and g.gold==100 and original==c, "No cost or change before decision "+desc)
				if old == new_kind:
					_check(host.menu.stack.is_empty(), "Never reapply "+desc)
					continue
				_check(host.menu.stack==["confirm"], "Show trade "+desc)
				var trade: Dictionary = host.menu.finish_trade
				_check(trade.cards[0]==original and _verify_one(trade.cards[1], new_kind,seal), "Preview "+desc)
				host.menu.press("no")
				_check(host.menu.stack.is_empty() and c==original and g.mine[0]==c and g.held.size()==1 and g.armed==0 and g.gold==100, "Cancel "+desc)
				g._held_on_card(0)
				host.menu.press("yes")
				_check(g.held.is_empty() and g.armed==-1 and g.gold==100-g._charm_cost(), "Charge once "+desc)
				_check(_verify_one(c,new_kind,seal) and g.mine[0]==c and g.pile.back()==c, "Deck, hand and shoe agree "+desc)
	for kind: String in Effects.FINISHES:
		for trait_key in ["neg","die","even","odd","star"]:
			var c: Dictionary = g._card(8,1,trait_key=="neg",trait_key=="star")
			if trait_key=="die": c.die=true
			if trait_key=="even": c.opts=[2,4,6]
			if trait_key=="odd": c.opts=[3,5,7]
			var original := c.duplicate(true)
			Effects.apply(c, "silver" if kind!="silver" else "bloom")
			c.rainbow = true
			Effects.apply(c,kind)
			_check(_verify_one(c,kind,true) and c.neg==original.neg and c.die==original.die and c.star==original.star and c.get("opts")==original.get("opts"), "Preserve "+trait_key+" with "+kind)


func _market_choices() -> void:
	for source in ["bet","shop"]:
		_new_table(["fetch"])
		g.phase = source
		g.held = [_once("ember")]
		for c in g.deck:
			c["rainbow"] = true
			Effects.apply(c, "silver")
		g._held_press(0)
		_check(g.phase=="pick" and g.pick_cards.size()==5, "Trade targets from "+source)
		var targets := _ids(g.pick_cards)
		g.press("pick/0")
		_check(host.menu.stack==["confirm"] and g.gold==100 and g.held.size()==1, "Deferred cost in "+source)
		host.menu.press("no")
		g.press("skip")
		_check(g.phase==source and g.held.size()==1 and g.gold==100, "Cancel keeps charm in "+source)
		g._held_press(0)
		_check(_ids(g.pick_cards)==targets, "No free reroll in "+source)
		var card: Dictionary = g.pick_cards[0]
		g._pick(0)
		host.menu.press("yes")
		_check(_verify_one(card,"ember",true) and card.ember==3 and g.phase==source, "Apply and resume "+source)
		_check(g.held.is_empty() and g.gold==100-g._charm_cost(), "Charge Fetch once in "+source)
	_new_table()
	var plain := _physical()
	g.phase = "pick"
	g.pick_kind = "bloom"
	g.pick_cards = [plain]
	g.resume_to = "bet"
	g._pick(0)
	_check(_verify_one(plain,"bloom",false) and plain.bloom==1 and host.menu.stack.is_empty(), "Plain targets need no trade")
	g.phase = "shop"
	for c in g.deck: Effects.apply(c, "crystal")
	g.held = [_once("crystal")]
	g._held_press(0)
	_check(g.held.size()==1 and g.phase=="shop","No eligible card costs nothing")
	for c in g.deck: c.rainbow=true
	plain.erase("rainbow")
	g._seal_card_pick()
	_check(g.pick_cards==[plain], "Exclude duplicate Rainbow targets")
	g._pick(0)
	_check(_verify_one(plain,"crystal",true) and host.menu.stack.is_empty(),"Seal stacks directly")


func _held_rainbow() -> void:
	for target in ["active", "pending", "stood", "frozen"]:
		_new_table(["fetch"])
		var c := _physical("silver")
		var face: Dictionary = g.mine[0]
		for other in g.deck:
			if int(other.id) != int(c.id): other.rainbow=true
		if target == "pending":
			g.split_wait = [[face]]
			g.mine[0] = g._sample(4, 2)
		elif target == "stood":
			g.split_done = [{"cards":[face], "stake":8, "doubled":false, "draw_id":-1}]
			g.mine[0] = g._sample(4, 2)
		elif target == "frozen":
			g.frost_card = c.duplicate(true)
			face.frozen_from = c.id
			face.id = -300
		g.spells.clear()
		g.held = [_once("seal_red")]
		g._held_press(0)
		_check(g.phase=="pick" and g.pick_cards==[c], "A seal can target a card without spells "+target)
		g.press("skip")
		_check(g.phase=="turn" and g.held.size()==1 and g.gold==100, "Cancel keeps Rainbow "+target)
		g._held_press(0)
		g._pick(0)
		_check(_verify_one(face,"silver",true) and c.rainbow and g.pile.back().rainbow and g.phase=="turn", "Apply to dealt copy "+target)
		_check(g.held.is_empty() and g.gold==100-g._charm_cost(), "Single Fetch fee "+target)
		if target=="frozen":
			_check(g.frost_card.rainbow,"Frozen seal persists")
	_new_table(["fetch"])
	g.spells = ["flip"]
	g.held = [_once("seal_red")]
	g._held_press(0)
	_check(g.phase=="pickspell" and g.gold==100, "Can still choose a spell")
	g.press("seal_card")
	_check(g.phase=="pick" and g.held.size()==1, "Can choose card instead")
	g.press("skip")
	g._held_press(0)
	g._seal(0)
	_check(g.seals.get("flip","")=="red" and g.gold==100-g._charm_cost() and g.held.is_empty(), "Spell uses a single seal and fee")


func _autos() -> void:
	for kind: String in Effects.FINISHES+[""]:
		_new_table(["goldsmith"])
		var card := _physical(kind, true,12)
		var expected: String = kind if kind!="" else "gilt"
		g.doubled=true
		g.double_draw=card.id
		g._smith_gild()
		_check(_verify_one(card,expected,true) and g.mine[0]==card, "Goldsmith with "+kind)
		_new_table()
		card = _physical(kind,true,13)
		g._gild_face(g.mine[0])
		_check(_verify_one(card,expected,true) and g.mine[0]==card, "Goldleaf with "+kind)
	_new_table()
	var c := _physical("bloom",true)
	c.bloom=9
	c.gilt=true
	c.silver=true
	var save: Dictionary = g._snapshot("bet")
	host.best["glimmerjack_market"] = save.duplicate(true)
	g = Game.new(host)
	host.game = g
	c = g.deck.back()
	_check(c.gilt and c.silver and c.bloom==9 and c.rainbow, "Do not silently strip a legacy save")
	g.phase="pick"
	g.pick_kind="ember"
	g.pick_cards=[c]
	g._pick(0)
	_check(host.menu.finish_trade.labels[0].contains("+9"), "Explain the lost bonus")
	host.menu.press("yes")
	_check(_verify_one(c,"ember",true), "An explicit swap settles a legacy stack")


func _mirrors() -> void:
	for path in ["deck","hand"]:
		_new_table()
		var c := _physical("ember",true)
		c.ember=1
		c.opts=[2,4,6]
		if path=="deck":
			g.phase="pick"
			g.pick_kind="mirror"
			g.pick_cards=[c]
			g.resume_to="bet"
			g._pick(0)
		else:
			g.mine[0]=c.duplicate(true)
			g.mine[0].pick=4
			g.held=[_once("mirror")]
			g._held_press(0)
			g._held_on_card(0)
		var copy: Dictionary = g.deck.back()
		_check(copy.id!=c.id and copy.ember==1 and copy.rainbow and copy.opts==c.opts and not copy.has("pick"), "Physical copy in "+path)
		copy.opts[0]=4
		_check(c.opts==[2,4,6], "Independent options in "+path)
		g.mine[0]=c.duplicate(true)
		g._pay("win","",false,false)
		_check(_ids(g.deck).has(copy.id) and not _ids(g.deck).has(c.id), "Breaking spares mirror in "+path)


func _burn_mask() -> void:
	var last_area := 30*42
	for step in Burn.END+1:
		var total := 0
		var ok := true
		for x in 30:
			var h := Burn.height_at(x,step)
			total += h
			if step>0 and h>Burn.height_at(x,step-1): ok = false
			if step<=Burn.LAST and x<16 and h<=12: ok = false
			for y in 42:
				var n := 0
				for patch: Rect2 in Burn.regions(step):
					if patch.has_point(Vector2(x,y)): n+=1
				if n!=int(y<h): ok = false
		_check(ok and total<=last_area, "Continuous burn contour with no holes at "+str(step))
		if step==0: _check(total==1260, "Three wins left, full card")
		if step==Burn.FIRST: _check(total<1170 and total>1000,"Two wins left, burned corner")
		if step==Burn.LAST: _check(total<900 and total>655,"One win left, large burn")
		if step==Burn.GONE: _check(total==0,"No card-shaped remnant")
		last_area = total
	var sample := {"ember":2,"rainbow":true}
	Effects.apply(sample,"silver")
	_check(Burn.stage(sample,22.0)==0 and sample.rainbow,"Replacement restores the whole card and preserves Rainbow")


func _ember() -> void:
	for frost in [false,true]:
		for skip in [false,true]:
			_new_table()
			var card:=_physical("ember",true)
			var physical_id:int=card.id
			if frost:
				g.dealer="cailleach"
				g.mine=[]
				g._run("p")
				_check(g.mine[0].frozen and g.frost_card.id==physical_id,"First frozen card")
				g.pile.append(card.duplicate(true))
			for how in ["win","push","lose","win","win"]:
				if frost:
					g.mine=[]
					g._run("p")
					_check(g.mine[0].id!=physical_id and Effects.owner(g.mine[0])==physical_id, "Fresh animation, same physical card")
				else:
					g.mine=[card.duplicate(true)]
				var face:Dictionary=g.mine[0]
				var left:=int(card.ember)-int(how=="win")
				var before:=int(g.gold)
				g._pay(how,"",false,false)
				var delta:int=g.gold-before
				_check(delta==(18 if how=="win" else (-8 if how=="lose" else 0)), "Ember + Rainbow pays both only on wins")
				var start := (3-left-int(how=="win"))*Burn.FIRST
				_check(Burn.stage(face,g.clock)==start,"No burn until the multiplier is shown")
				if skip: g._tally_skip()
				else: g._tally_tick(90.0)
				var stop := Burn.END if left==0 else (3-left)*Burn.FIRST
				_check(Burn.stage(face,g.clock+1.0)==stop, "Correct paper after "+how)
				if skip: _check(Burn.stage(face,g.clock)==stop, "Skipping advances the burn instantly")
				if not skip and how=="win":
					var mid := Burn.stage(face,g.clock+0.2)
					_check(mid>start and mid<stop,"The burn travels during a win")
				if left>0:
					_check(not card.has("ember_at") and not card.has("ember_wait") and Burn.stage(card,0)==stop,"Only the dealt face animates")
					_check(int(card.ember)==left and g._twin(face)==card and not face.has("spent"), "Only a winning hand spends a charge")
					if frost: _check(g.frost_card.ember==left,"Frozen counter")
					_check(g.pile.back().ember==left,"Shoe counter")
				else:
					_check(face.get("spent")=="ember" and g._twin(face)==null and g.frost_card.is_empty(), "Last win destroys Ember")
					_check(not _ids(g.pile).has(physical_id), "No waiting Ember")
					g._shuffle_shoe()
					_check(not _ids(g.pile).has(physical_id), "No Ember after shuffle")
					var save: Dictionary = g._snapshot("bet")
					host.best["glimmerjack_market"]=save.duplicate(true)
					var restored:=Game.new(host)
					_check(not _ids(restored.deck).has(physical_id) and not _ids(restored.pile).has(physical_id) and restored.frost_card.is_empty(), "No Ember on resume")
	_new_table()
	var silver:=_physical("silver",true)
	g._pay("lose","",false,false)
	_check(g.gold==96,"Silver refunds half a loss")
	g._pay("win","",false,false)
	_check(g.gold==108 and _verify_one(silver,"silver",true), "Rainbow on Silver pays x1.5 on a win")


func _crystal() -> void:
	var broken:=0
	for i in 128:
		_new_table()
		var c:=_physical("crystal",true)
		var animation:=c.duplicate(true)
		animation.id=10000+i
		animation.frozen=true
		animation.frozen_from=c.id
		g.frost_card=c.duplicate(true)
		g.mine=[animation]
		g.rng.seed=1000+i
		g._pay("win","",false,false)
		if i%2==0: g._tally_skip()
		else: g._tally_tick(90.0)
		_check(g.gold==124, "Sealed Crystal pays x3, including the last win")
		if animation.has("spent"):
			broken+=1
			_check(g.frost_card.is_empty() and g._twin(c)==null and not _ids(g.pile).has(c.id), "Shatter removes physical card from every store")
		else:
			_check(g._twin(c)==c and c.crystal and g.frost_card.crystal,"Intact Crystal stays")
	print("Seeded Crystal shatters: ",broken," / 128")
	_check(broken>10 and broken<55, "Both Crystal outcomes observed")


func _split_win() -> void:
	_new_table(["goldsmith"])
	var a:=_physical("ember",true)
	var b:=_physical("ember",true)
	a.ember=1
	b.ember=2
	g.mine=[b.duplicate(true),g._sample(10,2)]
	g.split_done=[{"cards":[a.duplicate(true),g._sample(10,2)],"stake":8,"doubled":true,"draw_id":a.id}]
	g._finish()
	g._tally_skip()
	_check(g.gold==136 and g.tally_sum==36,"Both split wins contribute")
	_check(g._twin(a)==null and b.ember==1 and not b.gilt,"Only the depleted ID is destroyed")


func _initialize() -> void:
	seed(123)
	host=Host.new()
	host.menu=Menu.new(host,null)
	_choices()
	_market_choices()
	_held_rainbow()
	_autos()
	_mirrors()
	_burn_mask()
	_ember()
	_crystal()
	_split_win()
	host.game=null
	host.menu=null
	g=null
	host.free()
	print("Card effects ", "FAIL" if failed else "PASS", " (",checks,")")
	quit(1 if failed else 0)
