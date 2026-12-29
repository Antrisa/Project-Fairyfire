extends RefCounted
const Words := preload("res://scripts/words.gd")
const ART := preload("table_buttons.png")
const ORIGINS := {40:0, 62:40, 54:102, 44:156, 65:200, 96:265, 86:361, 100:447,80:547,90:627,94:717,118:811,170:929,72:1099,70:1171}
const SYMBOLS := {"deck_go":0,"keep":1,"again":2,"leave":3,"book":5,"leave_shop":6,"book_close":7,"reroll":8}

static func _part(cv, at:Vector2, x:int, y:int, w:int, h:int) -> void:
	if h>20:
		# The sprite's side jewels are on row 9. Keep equal space on both
		# sides of that row, stretching the slim rails separately from it.
		var edge := 10 + floori((h - 20) * 0.25)
		cv.draw_texture_rect_region(ART,Rect2(at,Vector2(w,8)),Rect2(x,y,w,8))
		cv.draw_texture_rect_region(ART,Rect2(at+Vector2(0,8),Vector2(w,edge-8)),Rect2(x,y+8,w,1))
		cv.draw_texture_rect_region(ART,Rect2(at+Vector2(0,edge),Vector2(w,h-2*edge)),Rect2(x,y+9,w,1))
		cv.draw_texture_rect_region(ART,Rect2(at+Vector2(0,h-edge),Vector2(w,edge-9)),Rect2(x,y+10,w,1))
		cv.draw_texture_rect_region(ART,Rect2(at+Vector2(0,h-9),Vector2(w,9)),Rect2(x,y+11,w,9))
	elif h==20:
		cv.draw_texture_rect_region(ART,Rect2(at,Vector2(w,h)),Rect2(x,y,w,h))
	else:
		cv.draw_texture_rect_region(ART,Rect2(at,Vector2(w,9)),Rect2(x,y,w,9))
		cv.draw_texture_rect_region(ART,Rect2(at+Vector2(0,9),Vector2(w,9)),Rect2(x,y+11,w,9))

static func draw(host, clock:float, id:String, rect:Rect2, caption:String, main:bool=false, enabled:bool=true, stacked:bool=false) -> void:
	var w:=roundi(rect.size.x)
	var h:=roundi(rect.size.y)
	if w<30 or (h!=18 and h<20):
		host.button(id,rect,caption,main,enabled)
		return
	host.hits.append([id,rect,enabled])
	var cv=host.canvas
	var hover:bool=enabled and host.hover==id
	# A finger can slide off to cancel. Light only the button it started on.
	if enabled and id in ["hit", "stand", "double", "split"] and host.touch and host.touch_id == id and not host.touch_reading:
		hover = rect.has_point(host.touch_pos)
	var wager:=id.begins_with("wager/")
	var state:=4 if not enabled else (int(main)+2*int(hover))
	var pos:=rect.position.round()
	if ORIGINS.has(w):
		_part(cv,pos,ORIGINS[w],state*20,w,h)
	else:
		# Choice tile widths vary with the number of rewards. Tile the center at native scale.
		var mid:=floori(w*.5)
		_part(cv,pos,447,state*20,12,h)
		_part(cv,pos+Vector2(w-12,0),535,state*20,12,h)
		_part(cv,pos+Vector2(mid-5,0),492,state*20,10,h)
		for side in 2:
			var offset:=12 if side==0 else mid+5
			var stop:=mid-5 if side==0 else w-12
			while offset<stop:
				var count:=mini(stop-offset,22)
				_part(cv,pos+Vector2(offset,0),463,state*20,count,h)
				offset+=count
	if wager:
		var socket:=1 if main else (0 if enabled else 2)
		cv.draw_texture_rect_region(ART,Rect2(pos+Vector2(7,floori((h-11)*0.5)),Vector2(11,11)),Rect2(1241,11*socket,11,11))
	var ink:=Color("#fff3cf") if main or hover else Color("#efe7ff")
	var amount:=Color("#ffdf7d") if enabled else Color("#aaa0bd")
	if not enabled: ink=amount
	var s:=Words.t(caption).strip_edges()
	if id=="book": s=s.replace("  "," ")
	var left:=20 if wager else 8
	var avail:=w-left-8
	if h>=28 and (id in ["hit","stand","double","split"] or id.begins_with("bet/")):
		left = 5
		avail = w - 10
	var gap:=s.rfind("  ")
	var has_price:=gap>0 and (wager or id.begins_with("bet/") or id.begins_with("buy/") or id in ["sell","reroll"])
	var word:=s.left(gap) if has_price else s
	var price:=s.substr(gap+2) if has_price else ""
	# Two separate lines keep the full translated name and the exact price.
	if stacked and has_price and h >= 34:
		var face := "strong" if h >= 40 else "label"
		var gap_y := 16 if h >= 40 else 13
		for row in 2:
			var value := word if row == 0 else price
			var size: float = host.width(value, face)
			var fit := minf(1.0, (w - 10.0) / maxf(size, 1.0))
			var x := roundf((w - size * fit) * 0.5)
			var y := floorf((h - gap_y -  (20 if face == "strong" else 18)) * 0.5) + row * gap_y
			cv.draw_set_transform(pos + Vector2(x, y), 0.0, Vector2(fit, 1))
			host.txt(Vector2.ZERO, value, face, ink if row == 0 else amount)
		cv.draw_set_transform(Vector2.ZERO)
		return
	var spacer:=7 if has_price else 0
	var font: String = "label"
	if h>=28 and (id in ["hit","stand","double","split"] or host.width(word,"strong")+spacer+host.width(price,"strong")<=avail * 1.26):
		font="strong"
	if host.touch and id.begins_with("book_tab/"):
		left = 6
		avail = w - 12
		font = "body"
	if host.touch and host.canvas == host.top and h >= 36 and host.width(word,"headline") <= avail:
		font="headline"
	var total:float=host.width(word,font)+spacer+host.width(price,font)
	# Keep all the digits in free play. The layout only compresses when necessary.
	if total>avail and has_price:
		spacer=3
		total-=4
	if total>avail and font=="label" and id.begins_with("bet/") and price.length()>4:
		word=word.left(1)
		total=host.width(word,"label")+spacer+host.width(price,"label")
	var symbol:int=SYMBOLS.get(id,-1)
	if id=="leave_shop" and caption=="Face the Queen": symbol=4
	var icon_space:=17 if symbol>=0 and enabled and total+17<=avail else 0
	var scale_x:=minf(1.0,avail/maxf(total,1.0))
	var text_y:=floori((h-(20 if font in ["strong","body"] else 18))*0.5)
	if font=="headline": text_y=floori((h-25)*0.5)
	var at:=pos+Vector2(left+roundf((avail-total*scale_x-icon_space)*.5),text_y)
	if icon_space>0:
		cv.draw_texture_rect_region(ART,Rect2(at+Vector2(0,5 if font=="strong" else 4),Vector2(13,11)),Rect2(symbol*13,100,13,11))
		at.x+=icon_space
	if scale_x<1:
		cv.draw_set_transform(at,0.0,Vector2(scale_x,1))
		at=Vector2.ZERO
	host.txt(at,word,font,ink)
	if has_price:
		host.txt(at+Vector2(host.width(word,font)+spacer,0),price,font,amount)
	if scale_x<1: cv.draw_set_transform(Vector2.ZERO)
	if hover:
		# One passing glint confined to the trim. The text and hit box stay still.
		var t:=fposmod(clock,2.4)
		if t<.70:
			var x:=roundi(5+(w-11)*t/.70)
			cv.draw_rect(Rect2(pos+Vector2(x-2,1),Vector2(5,1)),Color("#fff1ac"))
			cv.draw_rect(Rect2(pos+Vector2(x,0),Vector2(1,3)),Color("#fffdf7"))
