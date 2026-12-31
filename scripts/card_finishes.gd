extends RefCounted
## Animated finishes, drawn only after the front of a playing card is visible.
## Every frame uses the 30x42 card grid, including the corner cuts. No shaders,
## per-card textures or draws from the game RNG. See tools/dev/bake_card_finishes.gd.
const Words := preload("res://scripts/words.gd")
const Burn := preload("res://scripts/ember_burn.gd")
const Effects := preload("res://scripts/card_effects.gd")
const ATLAS := preload("res://art/arcade/enchant/card_finishes.png")
const SIZE := Vector2(30,42)
const FRAMES := 40
const ICON_Y := 20*42
const ROW := {"gilt":0, "ember":1, "rainbow":2, "clover":3, "silver":4, "bloom":5, "crystal":6, "frozen":7}
const PEARL := 16
const FIRE := 17
const ASH := 18
const SHARDS := 19


static func _paint(cv, rect: Rect2, frame: int, row: int, opacity: float = 1.0) -> void:
	cv.draw_texture_rect_region(ATLAS, rect, Rect2(Vector2(frame,row)*SIZE,SIZE), Color(1,1,1,opacity))


static func stamp(cv, at: Vector2, kind: String) -> void:
	if ROW.has(kind):
		cv.draw_texture_rect_region(ATLAS,Rect2(at,Vector2(9,9)),Rect2(int(ROW[kind])*10,ICON_Y,9,9))


# Tiny, fixed-pitch print remains on the card when it is turned or fanned.
static func _count(cv, at: Vector2, text: String, color: Color) -> void:
	var p := at + Vector2(4,31)
	var width := 4*text.length()-1
	if width>15:
		p.y -= 3
	cv.draw_rect(Rect2(p-Vector2(2,0),Vector2(width+4,5)),Color("#221326"))
	cv.draw_rect(Rect2(p-Vector2(1,1),Vector2(width+2,7)),Color("#221326"))
	for j in text.length():
		var index := 10 if text[j]=="+" else int(text[j])
		cv.draw_texture_rect_region(ATLAS,Rect2(p+Vector2(4*j,0),Vector2(3,5)),Rect2(4*index,ICON_Y+10,3,5),color)


# Whole pixels of the face and foil disappear together. The decorative
# scorched edge is separate, so its embers can flicker without redrawing art.
static func burn_shadow(cv, at: Vector2, step: int) -> void:
	if step < Burn.GONE:
		cv.draw_texture_rect_region(ATLAS,Rect2(at-Vector2.ONE,Vector2(34,46)),Rect2(step*34,23*42,34,46))


static func _damaged_ember(cv, card: Dictionary, at: Vector2, clock: float, step: int) -> void:
	if step >= Burn.END: return
	var frame := posmod(floori(clock*12.0)+int(card.get("id",0))*11,FRAMES)
	var trick := bool(card.get("star",false)) or bool(card.get("die",false)) or card.has("opts")
	var court := int(card.rank)>=11 and not trick
	var detail := trick or court or bool(card.neg)
	var r := Rect2(at,SIZE)
	if step < Burn.GONE:
		Burn.paper(cv,ATLAS,at,Vector2(frame,9 if detail else 1)*SIZE,step)
		if card.get("rainbow",false):
			Burn.paper(cv,ATLAS,at,Vector2(frame,PEARL)*SIZE,step)
	if step==Burn.FIRST or step==Burn.LAST:
		_paint(cv,r,frame,21 if step==Burn.FIRST else 22)
	else:
		_paint(cv,r,step,ASH)
	# Only the hot edge remains for the final burn. No orphaned digits.
	if card.has("spent"): return
	var first := smoothstep(0.0,Burn.FIRST,step)
	var last := smoothstep(Burn.FIRST,Burn.LAST,step)
	var flame := Vector2(19,3)
	if court: flame = Vector2(19,16).lerp(Vector2(18,13),last)
	elif trick: flame = Vector2(2,30).lerp(Vector2(1,23),last)
	stamp(cv,at+flame.round(),"ember")
	var count := Vector2(0,-5*last)
	if trick: count = Vector2(9,0).lerp(Vector2(8,-10),last)
	_count(cv,at+count.round(),str(Burn.charges(card,step)),Color("#ffde77"))
	if card.get("rainbow",false):
		var gem := Vector2(2,16)
		if trick: gem = Vector2(20,29).lerp(Vector2(19,9),first)
		elif not court:
			gem = Vector2(10,30-4*first).lerp(Vector2(1,13),last)
			gem.x -= 2.0*sin(PI*last)
		stamp(cv,at+gem.round(),"rainbow")
	if card.get("frozen",false):
		var frost := Vector2(19,0) if trick else (Vector2(19,2) if court else Vector2(17,12))
		stamp(cv,at+frost,"frozen")


# Die, Even, Odd and Wild draw their own type. On scorched paper put
# the chosen value above the charge counter, clear of the new diagonal.
static func trick_name(h, at: Vector2, text: String, ink: Color, frost: bool = false) -> void:
	# Preserve any transform already used by a reveal, hovered or split card.
	var room := 18 if frost else 26
	var label := Words.t(text)
	if frost and h.width(label, "mark") > room:
		label = label.left(3) + "."
	for font in ["micro", "compact", "mark"]:
		if h.width(label, font) <= room or font == "mark":
			h.txt_c(at.x + (10 if frost else 15), at.y, label, font, ink)
			return


static func ember_trick(game, c: Dictionary, at: Vector2, ink: Color) -> void:
	var h = game.host
	var frost := bool(c.get("frozen",false))
	var seal := bool(c.get("rainbow",false))
	var center := 10 if seal else 14
	var name := "DIE"
	var value := "?"
	var sign_text := "-" if c.neg else ""
	if c.star:
		name = "NAME" if c.get("name",false) else "WILD"
		ink = Color("#ffe7a1") if c.neg else Color("#954a32")
	elif c.has("opts") and not c.get("die",false):
		var opts: Array = c.opts
		name = "EVEN" if int(opts[0])==2 else "ODD"
		value = sign_text + "%d %d %d" % [opts[0],opts[1],opts[2]]
	elif c.has("d1"):
		value = "%d %d" % [c.d1,c.d2]
	if c.has("pick"): value = sign_text+str(int(c.pick))
	trick_name(h, at, name, ink, frost)
	if c.star:
		game._suit(1,at+Vector2(center,15),4.0,Color("#be7928"))
		return
	var max_width := 17 if seal else 24
	if value.contains(" "):
		# Keep the alternatives distinct even when only a narrow corner
		# remains. Three digits separated by two visible gaps fit in 15px.
		var minus := value.begins_with("-")
		var rolls := value.trim_prefix("-").split(" ",false)
		var origin := at + Vector2(center-(3 if rolls.size()==2 else 7),13)
		if minus:
			h.canvas.draw_rect(Rect2(origin+Vector2(-2,2),Vector2(2,1)),ink)
			origin.x+=1
		for j in rolls.size():
			var glyph := Rect2(4*int(rolls[j]),ICON_Y+10,3,5)
			h.canvas.draw_texture_rect_region(ATLAS,Rect2(origin+Vector2(6*j,0),Vector2(3,5)),glyph,ink)
		return
	var number := "label" if h.width(value,"label")<=max_width else "micro"
	h.txt_c(at.x+center,at.y+7,value,number,ink)


# A seal goes over the print. A freeze is temporary and never hides its identity.
static func draw(cv, card: Dictionary, at: Vector2, clock: float) -> void:
	var damage := Burn.stage(card,clock)
	if damage > 0:
		_damaged_ember(cv,card,at,clock,damage)
		return
	if card.has("spent"):
		var step := clampi(int((clock-float(card.spent_at))*42.0),0,FRAMES-1)
		_paint(cv, Rect2(at,SIZE),step,SHARDS)
		return
	var kind := Effects.finish(card)
	var seal := bool(card.get("rainbow",false))
	var frozen := bool(card.get("frozen",false))
	if kind == "":
		if seal: kind = "rainbow"
		elif frozen: kind = "frozen"
		else: return
	var frame := posmod(floori(clock*12.0)+int(card.get("id",0))*11, FRAMES)
	var r := Rect2(at,SIZE)
	var trick := bool(card.get("star",false)) or bool(card.get("die",false)) or card.has("opts")
	var detail := int(card.rank)>=11 or bool(card.neg) or trick
	var row := int(ROW[kind])
	_paint(cv,r,frame,row+(8 if detail else 0))
	if seal and kind != "rainbow":
		_paint(cv,r,frame,PEARL)
	if kind == "ember":
		_paint(cv,r,frame,FIRE)
	var court := int(card.rank)>=11 and not trick
	var upper := at+Vector2(19,16 if court else 3)
	var lower := at+Vector2(2,30)
	stamp(cv, lower if trick else upper, kind)
	if kind == "ember":
		_count(cv,at+Vector2(9 if trick else 0,0),str(Burn.charges(card,damage)),Color("#ffde77"))
	if kind == "bloom":
		_count(cv,at+Vector2(8 if trick else 0,0),"+"+str(int(card.bloom)),Color("#ffb3df"))
	if seal and kind!="rainbow":
		var gem := lower
		if trick: gem = at+Vector2(20,29 if kind!="bloom" else 10)
		elif court: gem = at+Vector2(2,16)
		elif kind=="bloom": gem = at+(Vector2(13,30) if int(card.bloom)<10 else Vector2(1,12))
		elif kind=="ember": gem = at+Vector2(10,30)
		stamp(cv, gem, "rainbow")
	if frozen and kind!="frozen":
		stamp(cv,at+(Vector2(2,10) if trick else Vector2(19,2 if court else 16)),"frozen")


static func patron(cv, area: Rect2, clock: float, index: int) -> void:
	_paint(cv, area, posmod(floori(clock*12.0)+index*11,FRAMES),PEARL)
	stamp(cv,area.position+Vector2(area.size.x-10,1),"rainbow")


# Reuse the menu's confirm navigation, including Back and controller focus.
# Both sides use the same renderer and timestamp as a card on the table.
static func draw_trade(menu, view: Rect2, data: Dictionary, touch: bool, pad: bool) -> void:
	var h = menu.host
	var w := 372 if touch else 316
	var button_h := 38 if touch else 34
	var button_w := 132 if touch else 108
	var face := "read" if touch else "label"
	var span := 82 if touch else 70
	var room := span * 2 - 6
	var lines := maxi(h.lines(room, data.labels[0], face), h.lines(room, data.labels[1], face))
	var line_h := 17 if touch else 12
	var rule_lines := maxi(h.lines(room, data.rules[0], face), h.lines(room, data.rules[1], face))
	var height := 176 + button_h + (lines+rule_lines+1)*line_h
	var r := Rect2((view.get_center()-Vector2(w,height)*0.5).round(),Vector2(w,height))
	var cx := r.get_center().x
	var y: float = menu._box(r, menu.ask)+9
	for i in 2:
		var x := cx + (-span if i==0 else span)
		h.canvas.draw_set_transform(Vector2(x-30,y), 0, Vector2(2,2))
		h.game._draw_card(data.cards[i],Vector2.ZERO)
		h.canvas.draw_set_transform(Vector2.ZERO)
		var col: Color = h.INK if i==0 else h.GOLD
		var label: String = data.labels[i]
		var titles := text_rows(h, label, face, room)
		for n in titles.size():
			caption(h, Vector2(x,y+92+line_h*n), room, titles[n], face, col)
		var rules := text_rows(h, data.rules[i], face, room)
		var ry := y+93+lines*line_h
		for n in rules.size():
			caption(h, Vector2(x,ry+line_h*n), room, rules[n], face, h.MUTED)
	# A small gold arrow, drawn on the game's pixel grid.
	for i in 5:
		h.canvas.draw_rect(Rect2(cx+3+i,y+38+i,2,9-2*i),h.GOLD)
	h.canvas.draw_rect(Rect2(cx-8,y+41,11,3),h.GOLD)
	y += 102+line_h*(lines+rule_lines)
	h.txt_c(cx,y,data.note,face,h.TEAL)
	y = r.end.y - button_h - 12
	menu._btn("no",Rect2(cx-button_w-6,y,button_w,button_h),"Cancel",pad)
	menu._btn("yes",Rect2(cx+6,y,button_w,button_h),"Replace",not pad)


# Match the icons on the cards. Split a crowded key over two lines instead
# of squeezing an entire deck's worth of effects into a single line.
static func deck_key(h, area: Rect2, entries: Array) -> void:
	if entries.is_empty():
		return
	var span := 0.0
	for entry in entries:
		var icon := 11 if ROW.has(entry[0]) else 0
		var width: float = h.width(entry[1],"label")+icon+10.0
		entry.append(width)
		span += width
	var rows := [entries]
	if span>area.size.x:
		var split := 1
		var start_width := float(entries[0][3])
		while split < entries.size()-1 and start_width+entries[split][3]*0.5 < span*0.5:
			start_width += entries[split][3]
			split += 1
		rows = [entries.slice(0,split),entries.slice(split)]
	for r in rows.size():
		var y := roundf(area.get_center().y+(r-(rows.size()-1)*0.5)*16)
		var width := 0.0
		for entry in rows[r]: width += entry[3]
		var scale_x := minf(1.0,area.size.x/maxf(width,1))
		var x := roundf(area.get_center().x-width*scale_x*0.5)
		for entry in rows[r]:
			var step := float(entry[3])*scale_x
			var icon := 11 if ROW.has(entry[0]) else 0
			if icon>0:
				stamp(h.canvas,Vector2(roundf(x+3),y-4),entry[0])
			caption(h,Vector2(x+(step+icon)*0.5,y-7),step-icon-3,entry[1],"label",entry[2])
			x += step


static func caption(h, at: Vector2, room: float, content: String, font: String, color: Color) -> void:
	var width: float = h.width(content,font)
	if width<=room:
		h.txt_c(roundf(at.x),roundf(at.y),content,font,color)
	else:
		h.canvas.draw_set_transform((at-Vector2(room*0.5,0)).round(),0,Vector2(room/width,1))
		h.txt(Vector2.ZERO,content,font,color)
		h.canvas.draw_set_transform(Vector2.ZERO)


# Use the same shaped lines as the menu, including scripts without spaces.
static func text_rows(h, value: String, font: String, room: float) -> Array:
	if Words.locale != "en":
		return Array(h.typeface.rows(Words.t(value),font,room))
	var result := []
	var row := ""
	for word in value.split(" ",false):
		var trial := word if row.is_empty() else row+" "+word
		if not row.is_empty() and h.width(trial,font)>room:
			result.append(row)
			row = word
		else:
			row = trial
	if not row.is_empty(): result.append(row)
	return result


static func draw_description(h, area: Rect2, content: String) -> void:
	var font := "read" if h.touch else "label"
	var rows := text_rows(h,content,font,area.size.x)
	if rows.size()>2:
		font = "micro"
		rows = text_rows(h,content,font,area.size.x)
	var pitch := minf(16.0, area.size.y/maxi(1,rows.size()))
	var first := area.get_center().y-rows.size()*pitch*0.5
	for i in rows.size():
		caption(h,Vector2(area.get_center().x,first+pitch*i),area.size.x,rows[i],font,h.SCREEN_TEXT)
