extends RefCounted
const Words := preload("res://scripts/words.gd")
# Pixel coordinates are on the native 640 x 360 viewport.
const IDS := ["sorrel","thorn_queen","winter_king","glamourer","puck","moth_queen","piper","spider","coin_hag","changeling","brollachan","mirror_maid","huntress","spinner","bean_nighe","glaistig","cailleach","morrigan","erl_queen","moth_empress","queen","shadow_queen","royal_glamour"]
const Rivals := preload("res://scripts/rival_tables.gd")
const TRICKS := preload("res://art/arcade/waymarks/tricks.png")
const CORNERS := preload("res://art/arcade/waymarks/corners.png")
const NODES := preload("res://art/arcade/waymarks/route.png")
const BAG := preload("res://art/arcade/waymarks/purse.png")
const RIBBON := preload("res://art/arcade/waymarks/bookmark.png")
var low := false
var shake := 0.0
var count := 0
var age := 0.0
var first := ""
var visible_last_frame := false

func trick(cv: CanvasItem, inner: Rect2, id: String) -> void:
	var i := maxi(0, IDS.find(id))
	var at := (inner.get_center()-Vector2(10.5,10.5)).floor()
	var icon := Rivals.symbol(id)
	if icon != null:
		cv.draw_texture(icon, at)
		return
	cv.draw_texture_rect_region(TRICKS, Rect2(at,Vector2(21,21)), Rect2(i * 21, 0, 21, 21))

func corner(cv: CanvasItem, b: Rect2, id: String, fade: float) -> void:
	var i := IDS.find(id)
	var icon := Rivals.symbol(id)
	if icon == null and (i < 0 or i >= 22):
		return
	var p := Vector2(b.end.x, b.position.y).round()
	cv.draw_rect(Rect2(p + Vector2(-11,-2), Vector2(12,1)), Color("d9a551", fade))
	cv.draw_rect(Rect2(p + Vector2(1,0), Vector2(1,11)), Color("d9a551", fade))
	if icon != null:
		cv.draw_texture_rect(icon, Rect2(p+Vector2(-4,-8), Vector2(13,13)), false, Color(Color.WHITE,fade))
		return
	cv.draw_texture_rect_region(CORNERS, Rect2(p+Vector2(-4,-8), Vector2(13,13)), Rect2(i*13,0,13,13), Color(Color.WHITE,fade))

func found(label: String) -> void:
	if count == 0:
		first = label
		age = 0.0
	count += 1
	if age > 0.55:
		age = 0.55

func tick(g, dt: float) -> void:
	if visible_last_frame and count > 0:
		age += dt
		if age >= 2.55:
			count = 0
	shake = maxf(0.0, shake - dt)
	if g.phase not in ["bet","shop","reward","result"] or g.holding or roundi(g.gold_shown) != g.gold:
		return
	var poor: bool = g.gold <= 2 * int(g._bets()[0])
	if poor and not low:
		shake = 0.54
		g.host.sfx("gt_low_purse", 1.0, -4.0)
	low = poor

func glint(cv: CanvasItem, p: Vector2, a: float) -> void:
	var col := Color(1,0.95,0.7,a)
	cv.draw_rect(Rect2(p-Vector2(2,0),Vector2(5,1)),col)
	cv.draw_rect(Rect2(p-Vector2(0,2),Vector2(1,5)),col)

func stats(g, p: Rect2) -> void:
	var cv: CanvasItem = g.host.canvas
	var cash := roundi(g.gold_shown)
	var minimum := maxi(1,int(g._bets()[0]))
	if g.host.width(str(cash),"strong") <= 48:
		var k := 0 if cash < minimum else (1 if cash <= 2*minimum else (2 if cash < 6*minimum else 3))
		var dx := roundf(2.7 * shake * sin(54.0 * shake))
		var dy := -roundf(3.0 * shake * absf(cos(39.0 * shake)))
		var pos := p.position + Vector2(56+dx,12+dy)   # (3 px in: it clipped the box edge. Z, 12 Dec)
		cv.draw_texture_rect_region(BAG,Rect2(pos,Vector2(20,18)),Rect2(k*20,0,20,18))

# These are display states only. The table reserves the next opponent when it opens.
const SEALED := 0
const CLEARED := 1
const CURRENT := 2
const NEXT := 3
const LEFT := 193
var portraits := {}


func _right(g) -> int:
	return roundi(g.host.view.size.x) - 30


func has_route(g) -> bool:
	return g.phase not in ["title", "book", "decks"]

func _state(g, n: int) -> int:
	if n <= g.rounds_done:
		return CLEARED
	if n == g.round_no:
		return CURRENT
	if n == g.round_no + 1 and g.next_dealer != "":
		return NEXT
	return SEALED

func _who(g, n: int) -> String:
	match _state(g,n):
		NEXT:
			return g.next_dealer
		CURRENT:
			return g._look_id()
		CLEARED:
			if n > 0 and n <= g.beaten.size():
				var name := str(g.beaten[n-1]).trim_suffix(", Crowned")
				for id in g.DEALERS:
					if str(g.DEALERS[id][0]) == name:
						return str(id)
	return ""

func _connector(cv: CanvasItem, x: int, y: int, state: int, time: float) -> void:
	var base := Color("#504168")
	var edge := Color("#8a70ad")
	if state == CURRENT or state == CLEARED:
		base = Color("#276369")
		edge = Color("#73c9ad")
	elif state == NEXT:
		base = Color("#466086")
		edge = Color("#a1dcff")
	cv.draw_rect(Rect2(x,13,y-x,1),Color("#100c1b"))
	cv.draw_rect(Rect2(x,12,y-x,1),base)
	var m := roundi(0.5*(x+y))
	if state == NEXT:
		for j in 2:
			var col := edge.lerp(Color.WHITE,0.5+0.5*sin(4.0*time-j*1.9))
			for i in 5:
				cv.draw_rect(Rect2(m+4*j-absi(i-2),10+i,1,1),col)
	else:
		cv.draw_rect(Rect2(m-1,11,3,3),base)
		cv.draw_rect(Rect2(m,11,1,3),edge)
		cv.draw_rect(Rect2(m-1,12,3,1),edge)
		if state != SEALED:
			cv.draw_rect(Rect2(m,12,1,1),Color("#d6fff0"))

func inspecting(g, mouse: Vector2) -> bool:
	if g._rider_lesson() or not has_route(g) or g.deck_view or g.host.dragging or g._af_busy():
		return false
	if g.host.menu != null and g.host.menu.active():
		return false
	var half := 0.5*(_right(g)-LEFT)/(float(g.HUNT_LEN-1) if g._hunt() else float(g.RUN_LEN))
	return mouse.y>=3 and mouse.y<23 and mouse.x>=LEFT-half and mouse.x<_right(g)+half

func route(g, mouse: Vector2) -> void:
	if not has_route(g):
		return
	var h = g.host
	var cv: CanvasItem = h.canvas
	var finish: int = g.HUNT_LEN if g._hunt() else g.RUN_LEN+1
	var length := finish
	var start := 1
	# Scroll through free play, retaining the original crown in the history.
	if g.house_broken and g.phase != "won":
		start = maxi(1,g.round_no-length+3)
	var step := float(_right(g)-LEFT)/(length-1)
	var can_hover := inspecting(g,mouse)
	var hot := -1
	var anchor := 0
	var prev := LEFT
	for j in length:
		var n := start + j
		var x := roundi(LEFT + j*step)
		if j > 0:
			_connector(cv,prev,x,_state(g,n),g.clock)
		prev = x
	for j in length:
		var n := start+j
		var x := roundi(LEFT + j*step)
		var state := _state(g,n)
		var is_mid: bool = g._hunt() and n in g.HUNT_BOSSES
		var kind := 2 if n == finish else (1 if is_mid else 0)
		if can_hover and j == clampi(roundi((mouse.x-LEFT)/step),0,length-1):
			hot = n
			anchor = x
			cv.draw_rect(Rect2(x-9,21,19,1),h.GOLD)
		var at := Rect2(x-16,3,33,19)
		cv.draw_texture_rect_region(NODES,at,Rect2(state*33,kind*19,33,19))
		if state == CURRENT or n == hot:
			glint(cv,Vector2(x-2,9),1.0 if hot==n else pow(0.5+0.5*cos(3.7*g.clock),5))
	if chase_shown(g):
		_draw_riders(g,step)
	if hot > 0:
		_hover_panel(g,hot,anchor,finish)

func _hover_panel(g, n: int, x: int, finish: int) -> void:
	var h = g.host
	var cv: CanvasItem = h.canvas
	var id := _who(g,n)
	var state := _state(g,n)
	var kind := Words.t("DEALER")
	if n == finish:
		kind = Words.t("FINAL BOSS")
	elif g._hunt() and n in g.HUNT_BOSSES:
		kind = Words.t("BOSS")
	elif n > finish:
		kind = Words.t("FREE PLAY")
	var caption := str(["",Words.t("CLEARED"),Words.t("CURRENT"),Words.t("NEXT")][state])
	var kicker := (caption+" "+kind).strip_edges()+Words.t("   /   TABLE ")+str(n)
	var tint: Color = [h.MUTED,h.TEAL,h.GOLD,Color("#aae2ff")][state]
	var name := ""
	var body := ""
	if id != "":
		var key := "queen" if id=="shadow_queen" else id
		name = Words.t(g.DEALERS[key][0])
		body = g._dealer_rule(key, n > finish)
		if id == "shadow_queen":
			name = Words.t("The Shadow Queen")
			body = Words.t(g.QUEEN_POWERS[g.SHADOW_AT])
		elif g._hunt() and n == finish:
			body = Words.t(g.FINAL_BOSSES[g.final_boss][2])
		if not portraits.has(id):
			portraits[id] = g._texture("res://art/arcade/dealers/%s/power_tile.png" % id)
	else:
		body = Words.t("Revealed at table %d.") % (n-1) if state==SEALED else Words.t("Table cleared.")
	var portrait: Texture2D = portraits.get(id)
	var tw := 172 if id!="" else 145
	var margin := 73 if portrait != null else 9
	var row := 33 if name!="" else 18
	var face_name := "read" if h.touch else "label"
	var gap := 17 if h.touch else 11
	if h.touch:
		tw = 278
		row += 6
	var height := maxi(74 if portrait != null else 0,row+gap*h.lines(tw,body,face_name)+9)
	var width := margin+tw+9
	var left := clampi(x-roundi(width*0.5),8,roundi(h.view.size.x)-8-width)
	var box := Rect2(left,27,width,height)
	cv.draw_colored_polygon(h.cut_rect(box.grow(2),6),Color("#0f0b19"))
	cv.draw_colored_polygon(h.cut_rect(box,5),tint)
	cv.draw_colored_polygon(h.cut_rect(box.grow(-1),4),Color("#211932"))
	cv.draw_colored_polygon(h.cut_rect(box.grow(-3),3),Color("#302448"))
	for i in 5:
		cv.draw_rect(Rect2(x-i,23+i,2*i+1,1),tint)
	if portrait != null:
		var face := Rect2(left+7,35,58,58)
		cv.draw_colored_polygon(h.cut_rect(face.grow(1),5),h.OCHRE)
		cv.draw_colored_polygon(h.cut_rect(face,4),h.BACK)
		cv.draw_texture(portrait,face.position)
	var tx := left+margin
	h.txt(Vector2(tx,33),kicker,"micro",tint)
	if name!="":
		h.txt(Vector2(tx,44),name,"strong" if h.width(name,"strong")<=tw else "label",h.IVORY)
	h.wrap(Vector2(tx,27+row),tw,body,face_name,h.INK,gap)

func notice(h, p: Rect2, can_show: bool) -> void:
	visible_last_frame = can_show
	if count == 0 or not can_show:
		return
	var v := smoothstep(0.0,0.21,age)*(1.0-smoothstep(2.3,2.55,age))
	if v < 0.05: return
	var q := p.position
	var cv: CanvasItem = h.canvas
	var wide := p.size.x >= 111
	var labels := p.grow(-4)
	cv.draw_colored_polygon(h.cut_rect(p, 4), Color("#ac7840", v))
	cv.draw_colored_polygon(h.cut_rect(p.grow(-1), 3), Color("#1c142f", minf(1, v * 3)))
	var drop := floori(32 * v)
	if wide:
		labels.position.x += 23
		labels.size.x -= 23
		if drop > 0:
			cv.draw_texture_rect_region(RIBBON, Rect2(q + Vector2(5, 0), Vector2(20, drop)), Rect2(0, 32 - drop, 20, drop))
			glint(cv, q + Vector2(23, 8), pow(0.5 + 0.5 * cos(7 * age - 2.7), 4))
	if v > 0.55:
		var hud := preload("res://scripts/table_hud.gd")
		var info := hud.word("GRIMOIRE  +%d")%count
		var s: String = first if count == 1 else hud.word("%d new entries")%count
		if h.width(s,"label") > labels.size.x * 1.16: s = hud.word("New entry")
		hud.center(h, Rect2(labels.position, Vector2(labels.size.x, 13)), info,"micro", h.GOLD)
		hud.center(h, Rect2(labels.position + Vector2(0, 13), Vector2(labels.size.x, 14)), s,"label", h.INK)


# The hunt overlay leaves all eight original node positions and hit targets in place.
const HORSES := preload("res://art/arcade/title/hunt_riders.png")
const HORN := preload("res://art/arcade/patrons/horn.png")
var horse_mask: Texture2D
var burnt_marks: Texture2D

func _burnt() -> Texture2D:
	if burnt_marks == null:
		var atlas:=NODES.get_image()
		if atlas.is_compressed(): atlas.decompress()
		atlas.convert(Image.FORMAT_RGBA8)
		for y in atlas.get_height():
			for x in atlas.get_width():
				var old:=atlas.get_pixel(x,y)
				if old.a <= 0.0: continue
				var shade:=old.get_luminance()
				var fire:=Color("#2a122a").lerp(Color("#e24849"),pow(shade,1.6))
				if shade>0.84: fire=fire.lerp(Color("#ffb974"),(shade-0.84)/0.16)
				atlas.set_pixel(x,y,Color(fire,old.a))
		burnt_marks=ImageTexture.create_from_image(atlas)
	return burnt_marks

func chase_shown(g) -> bool:
	return g._hunt_table() and g.ride_left >= 0 and has_route(g) and g.phase not in ["won","over"]


func _sprite(cv: CanvasItem, pos: Vector2, group: int, frame: int, scale: float, ink: Color, edge: Color) -> void:
	# Reuse the eight gallop poses from the title. Make the silhouette legible at HUD scale.
	if horse_mask == null:
		var atlas := HORSES.get_image()
		if atlas.is_compressed(): atlas.decompress()
		atlas.convert(Image.FORMAT_RGBA8)
		for y in atlas.get_height():
			for x in atlas.get_width():
				var pixel := atlas.get_pixel(x,y)
				if pixel.a > 0.0:
					var shade := clampf(0.72 + pixel.r * 0.57,0.0,1.0)
					atlas.set_pixel(x,y,Color(shade,shade,shade,pixel.a))
		horse_mask = ImageTexture.create_from_image(atlas)
	var sz := Vector2(roundf(64*scale),roundf(48*scale))
	var source := Rect2(frame*64,group*48,64,48)
	var at := Rect2((pos-sz*0.5).round(),sz)
	cv.draw_set_transform(pos.round(),0.0,Vector2(-1,1))
	at.position-=pos.round()
	for offset in [Vector2(0,1),Vector2(1,0),Vector2(-1,0),Vector2(0,-1)]:
		cv.draw_texture_rect_region(horse_mask,Rect2(at.position+offset,sz),source,edge)
	cv.draw_texture_rect_region(horse_mask,at,source,ink)
	cv.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)


func _draw_riders(g, step:float) -> void:
	var h=g.host
	var cv:CanvasItem=h.canvas
	var s:float=g.clock-g.ride_time
	var finished:bool=g.round_no>=8 or (g.round_no==7 and g.dealer_stack<=0)
	var held:bool=g.round_no==6 and g.dealer_stack>0 and not finished
	var paused:bool=g.phase in ["shop","sweep","reward","pack","swap","pick","pickdark","pickspell"] or held
	var saving:bool=g.ride_gain>0 and s<1.40 and not finished and not held
	var catching:bool=g.ride_left==0 and not finished
	var urgent:bool=g.ride_left<=g.RIDE_WARN and not (held or paused or finished)
	var tint:=Color("#ff704f") if urgent else Color("#ffd085")
	if held: tint=Color("#92d9ff")
	elif saving or finished: tint=Color("#91f3c6")
	var plaque:=Rect2(96,4,76,17)
	if not h.touch or not h._pause_shown():
		if not h.touch: h.txt(Vector2(11,4),"Glimmerjack","strong",h.OCHRE)
		else: h.txt(Vector2(11,4),"HUNT","strong",h.OCHRE)
	var fill:=Color("#37203f")
	if urgent: fill=Color("#701e37").lerp(Color("#a4323a"),0.22*(1.0+sin(g.clock*5.5)))
	elif held: fill=Color("#1b3356")
	elif finished or saving: fill=Color("#143f3c")
	cv.draw_colored_polygon(h.cut_rect(plaque,3),tint.darkened(0.3))
	cv.draw_colored_polygon(h.cut_rect(plaque.grow(-1),2),fill)
	if held:
		for i in 2: cv.draw_rect(Rect2(102+4*i,9,2,7),tint)
	elif finished:
		for i in 3: cv.draw_rect(Rect2(101+i,12+i,2,2),tint)
		for i in 6: cv.draw_rect(Rect2(104+i,14-i,2,2),tint)
	elif saving:
		h.txt_c(107,5,"+"+str(g.ride_gain),"body",tint)
	else:
		cv.draw_texture_rect(HORN,Rect2(98,5,16,15),false)
	var label := Words.t("%d DEAL" if g.ride_left == 1 else "%d DEALS") % g.ride_left
	if held: label = Words.t("%d PAUSED") % g.ride_left
	if finished: label = Words.t("CLEAR!")
	if catching: label = Words.t("CAUGHT!")
	if saving: label = Words.t("%d LEFT") % g.ride_left
	var face:="body" if h.width(label,"body")<=54 else "label"
	h.txt_c(142,5 if face=="body" else 6,label,face,Color("#fff2bf") if urgent else tint)
	if finished: return
	var left:=float(g.ride_left)
	var bonus:=float(g.ride_gain)
	if s<0.85 and g.ride_from>=0 and g.ride_from!=g.ride_left and not held:
		left=lerpf(float(g.ride_from),maxf(1,float(g.ride_left)-bonus) if bonus>0 else float(g.ride_left),smoothstep(0.0,0.30,s))
		if bonus>0: left=lerpf(left,float(g.ride_left),smoothstep(0.31,0.82,s))
	var at:=maxi(4,g.round_no)
	var player:=LEFT+step*(at-1)
	# 8 deals per full tile. Only the very start is compressed to clear the Menu.
	var distance:float=step*left/float(g.TRAIL_DEALS)
	if at==4 and left>16.0: distance-=26.0*clampf((left-16.0)/float(g.TRAIL_DEALS),0.0,1.0)
	var tip:=roundi(maxf(LEFT+11,player-15.0-distance))
	if catching: tip=roundi(lerpf(float(tip),player,smoothstep(0.31,0.63,s)))
	var riding:bool=not paused and g.ride_from!=g.ride_left and s<0.55
	var beat:float=s*1.95 if riding else 0.0
	var warn:=Color("#ff4c46") if urgent else Color("#eb604e")
	if held: warn=Color("#9dd5f1")
	var track:=Color("#a13448") if not held else Color("#476398")
	# Ember trail only on the portion the Hunt has overtaken.
	cv.draw_rect(Rect2(LEFT,12,maxi(0,tip-LEFT),1),track)
	for n in at-1:
		var x:=roundi(LEFT+n*step)
		if x>=tip-4: break
		var kind:=1 if n+1 in g.HUNT_BOSSES else 0
		cv.draw_texture_rect_region(_burnt() if not held else NODES,Rect2(x-16,3,33,19),Rect2(33,kind*19,33,19),Color.WHITE if not held else Color("#bbeeff"))
	for k in 10:
		var dist:=posmod(7*k+roundi(44.0*beat),43)
		var px:=tip-12-dist
		if px<176: continue
		cv.draw_rect(Rect2(px,12+(k*7)%13-6,2 if k%3==0 else 1,1),Color(warn,(1.0-dist/45.0)*0.95))
	var edge:=Color("#270f28")
	# Pack bunches up at the start. Gold remains the active dealer.
	if tip>235: _sprite(cv,Vector2(tip-47,14),2,(floori(8.0*beat)+2)%8,0.32,Color("#dd515a") if not held else Color("#7992c7"),edge)
	if tip>218: _sprite(cv,Vector2(tip-30,10),1,(floori(8.0*beat)+5)%8,0.36,Color("#ff8660") if not held else warn,edge)
	_sprite(cv,Vector2(tip-10,13),0,floori(8.0*beat)%8,0.43,Color("#ffecba") if urgent else (Color("#c6ebff") if held else Color("#ffb885")),track)
	if urgent and not catching:
		for k in 2:
			var px:=tip+1+k*2
			if px<player-15: cv.draw_rect(Rect2(px,11+k,1,3-2*k),warn)
