extends SceneTree
## Bake transparent, pixel-aligned full-card finishes. This runs in the editor's
## headless build, never during play. It reads no card art and changes no saves.
## godot --headless --script res://tools/dev/bake_card_finishes.gd
const PATH := "res://art/arcade/enchant/card_finishes.png"
const W := 30
const H := 42
const FRAMES := 40
const GLASS := 16
const FIRE := 17
const ASH := 18
const SHARDS := 19
const GLYPHS := 20 * H
const TOASTED := 21
const SEARED := 22
const SHADOW_Y := 23 * H
const Burn := preload("res://scripts/ember_burn.gd")
enum { GILT, EMBER, RAINBOW, LUCKY, SILVER, BLOOM, CRYSTAL, FROZEN }
# Ink, middle, light, specular. The pearl rim instead follows the opal field.
const METALS := [
	["#803814", "#dc7917", "#ffcc42", "#fff5a2"],
	["#4e0e25", "#c33519", "#ff7919", "#ffdf65"],
	["#533584", "#a178e6", "#fde3ff", "#ffffff"],
	["#074331", "#169957", "#63da62", "#feff96"],
	["#273756", "#657fa3", "#c8daef", "#ffffff"],
	["#7d183e", "#d23e71", "#ff89ad", "#fff1c7"],
	["#122b78", "#2767de", "#45dfff", "#f1ffff"],
	["#246388", "#66badf", "#bcf1ff", "#ffffff"],
]
const FIELDS := [
	["#c46a16", "#ffae20", "#ffda50", "#ffe87c", "#fff7b1", "#ffe372", "#e49018", "#ffb82d"],
	["#63152e", "#bc2330", "#ed4425", "#ff6a2a", "#ff9b36", "#ffc262", "#ffde93"],
	["#ff7fb7", "#ffc2a4", "#fff49b", "#70f3c2", "#69e7fa", "#919fff", "#d597ff", "#ff93eb"],
	["#108452", "#25b765", "#6bdd77", "#a9ee78", "#dbff99", "#97e998", "#33c99e"],
	["#607996", "#92a8c4", "#d5e5f7", "#f3faff", "#ffffff", "#d2deec", "#7793b9", "#c4d2df"],
	["#ba285f", "#ff5d8d", "#ff8db1", "#ffacca", "#ffdbcd", "#ffbfc7", "#ff84af"],
	["#353b9a", "#3563eb", "#5896ff", "#5de2ff", "#a4fdff", "#ddaaff", "#83a6ff"],
	["#5095cc", "#6ed5ff", "#98e5ff", "#acfcff", "#c4f5ff", "#e0fcff", "#fbffff"],
]
var sheet := Image.create(W*FRAMES, SHADOW_Y + 46, false, Image.FORMAT_RGBA8)
var fields := []
var metals := []


func _initialize() -> void:
	for row in FIELDS:
		fields.append(row.map(func(s): return Color(s)))
	for row in METALS:
		metals.append(row.map(func(s): return Color(s)))
	for frame in FRAMES:
		for kind in 8:
			_paint(kind, frame)
		_fire(frame)
		_spent(frame)
		_burn_edge(ASH,frame,frame,false)
		_burn_edge(TOASTED,frame,Burn.FIRST,true)
		_burn_edge(SEARED,frame,Burn.LAST,true)
		_burn_shadow(frame)
	_symbols()
	if sheet.save_png(PATH) != OK:
		quit(1)
		return
	print("Finishes ", sheet.get_size(), " saved")
	quit()


func _ramp(k: int, q: float) -> Color:
	var row: Array = fields[k]
	var a := fposmod(q, 1.0) * row.size()
	var i := floori(a)
	var col: Color = row[i % row.size()]
	return col.lerp(row[(i+1) % row.size()], floorf((a-i)*4.0)*0.25)


# Fixed grain and stars, never the table RNG.
func _grain(x: int, y: int) -> float:
	return float(posmod(x*131 + y*263 + x*y*89 + (x+17*y)*(x+7*y)*13, 251)) / 251.0


func _lobe(v: float, width: float) -> float:
	return maxf(0.0, 1.0-absf(v)/width)


func _facet(x: int, y: int) -> int:
	# Split staggered rhombi to give every facet a different plane.
	var a := (x*2+y+3)
	var b := (x-y+60)
	var col := a / 17
	var row := b / 13
	return posmod(col*5+row*3+(2 if (a%17)*13 > (b%13)*17 else 0), 7)


func _paint(k: int, frame: int) -> void:
	var time := float(frame) / FRAMES
	var t := TAU*time
	var m: Array = metals[k]
	var shift := sin(t)
	for y in H:
		for x in W:
			var i := mini(x,29-x)
			var j := mini(y,41-y)
			# Match the three-pixel chamfers of both sprite families.
			var edge := mini(mini(i,j),i+j-3)
			if edge < 0:
				continue
			var uv := Vector2(x-14.5,y-20.5)
			var d := absf(uv.x)+absf(uv.y)*0.77
			var grain := _grain(x,y)
			var band := (x*0.89+y*0.65)*0.021
			var gloss := _lobe(fposmod(band-1.42*time+0.20,1.42)-0.22,0.13)
			var tone := Color.WHITE
			var light := 0.0
			var alpha := 0.86
			var pearl := Color.TRANSPARENT
			match k:
				GILT:
					# Hammered leaf with an engraved lozenge and broad reflected light.
					tone = _ramp(k, band*1.28 + shift*0.075 + grain*0.032)
					if int(d*1.2) in [14,18] or (i==3 and j in [9,10,15,26]):
						tone = tone.lerp(m[0],0.38)
					elif int(d*1.2) in [15,19] or grain>0.964:
						tone = tone.lerp(m[3],0.78)
					light = gloss*0.71
					alpha = 0.95
				EMBER:
					var heat := clampf(0.13+0.49*(float(y)/H) + 0.17*(1.0-minf(1.0,i/7.0))+0.08*grain+0.029*sin(t*2+x*0.45),0,0.85)
					tone = _ramp(k, heat)
					if i <= 3 and j > 3:
						tone = tone.lerp(m[0],0.45)
					if grain > 0.943:
						tone = tone.lerp(m[0],0.32)
					alpha = 0.88
				RAINBOW:
					# Interference bands change hue and brightness independently.
					var bend := 0.055*sin(y*0.28+t)+0.037*sin(x*0.31-t)
					var wave := band*1.26 + bend
					var hue := _ramp(k, wave+0.13*sin(t+0.3))
					var sweep := fposmod(wave-time+1.0,1.0)
					light = 0.83*_lobe(sweep-0.46,0.093)+0.44*_lobe(sweep-0.61,0.034)
					tone = hue.lerp(Color.WHITE,0.07)
					pearl = hue.lerp(Color.WHITE,light)
					pearl.a = 0.20 + light*0.48
					alpha = 0.84
				LUCKY:
					tone = _ramp(k,0.14+0.36*(1.0-minf(1.0,d/23.0))+0.13*(1.0+sin(band*8+t*0.5)*sin(t*0.5)))
					if posmod(x+y,8)==0 or posmod(x-y,8)==0:
						tone = tone.lerp(m[3],0.29)
					light = gloss*0.34
				SILVER:
					tone = _ramp(k,band*1.55 - shift*0.085 + grain*0.04)
					if y%4==1:
						tone = tone.lerp(m[0],0.08)
					if int(d) in [11,14,18]:
						tone = tone.lerp(m[1],0.29)
					light = gloss*0.9
					alpha = 0.94
				BLOOM:
					var petals := cos(5.0*uv.angle())
					tone = _ramp(k,0.25+0.16*petals+0.24*(1.0-clampf(uv.length()/24.0,0,1))+0.04*shift)
					if int(uv.length()+2*petals) in [12,16]:
						tone = tone.lerp(m[3],0.49)
					light = gloss*0.31
				CRYSTAL:
					var facet := _facet(x,y)
					tone = _ramp(k,(facet+0.55+0.47*sin(t+facet))/7.0)
					light = _lobe(fposmod(t+facet,TAU)-PI,0.69)*0.35
					if (x*2+y+3)%17==0 or (x-y+60)%13==0:
						tone = tone.lerp(m[3],0.45)
					alpha = 0.77
				FROZEN:
					tone = _ramp(k,0.22+0.45*absf(sin(band*8+grain*0.28))+0.09*shift)
					if i < 3 or (y<12 and y<=3+int(_grain(x,7)*8.0)):
						tone = tone.lerp(m[3],0.71)
					if grain>0.90:
						tone = Color.WHITE
					light = gloss*0.42
			tone = tone.lerp(Color.WHITE,light)
			var detail := tone
			var depth := smoothstep(6.5,12.5,uv.length())
			# The middle stays transparent where the ink of the suit is most dense.
			tone.a = alpha*(0.055+0.945*depth)
			# A soft pocket around the index avoids a hard rectangle of bare paper.
			# Even the darkest foil is light behind the ink on the number cards.
			var a := Vector2(maxf(0.0,x-10.0),maxf(0.0,y-9.0))
			var b := Vector2(maxf(0.0,20.0-x),maxf(0.0,32.0-y))
			var clear := smoothstep(0.0,7.5,minf(a.length(),b.length()))
			var corner := clear < 0.74
			tone = tone.lerp(Color(1,0.98,0.90,tone.a),0.57*(1.0-clear))
			tone.a *= 0.045+0.955*clear
			# Preserve the eyes, suit, and shadow index on reversible court cards.
			var centre := smoothstep(1.0,8.0,absf(uv.x))
			detail.a = (0.065+0.15*centre+0.17*light)*(0.23+0.77*clear)
			pearl.a *= (0.50+0.5*centre)*(0.055+0.945*clear)
			if edge < 2:
				var metal := _bevel(k, m, x, y, edge, time, tone)
				tone = metal
				detail = metal
				pearl = Color(metal,0.46)
			elif edge == 2 and not corner:
				tone = Color(m[0],0.67)
				detail = Color(m[0],0.43)
			elif edge <= 3 and j > 10 and ((x+y)%9==0):
				tone = Color(m[3],0.87)
				detail = Color(m[3],0.82)
			sheet.set_pixel(frame*W+x, k*H+y, tone)
			sheet.set_pixel(frame*W+x, (k+8)*H+y, detail)
			if k == RAINBOW:
				sheet.set_pixel(frame*W+x, GLASS*H+y, pearl)
	_ornaments(k, frame)


func _bevel(k: int, m: Array, x: int, y: int, edge: int, time: float, tint: Color) -> Color:
	var along := x + y*0.76
	var facing := y<2 or x<2
	var lit := _lobe(fposmod((along/35.0-time)*2.0,1.0)-0.5,0.19)
	var shiny := posmod(int(along),12) in [0,1,2,5]
	var metallic: Color
	if edge==0:
		metallic = m[0] if not facing or not shiny else m[1]
	else:
		metallic = m[3] if shiny else (m[2] if facing else m[1])
		if k==RAINBOW: metallic = Color.from_hsv(fposmod(along*0.029+sin(time*TAU)*0.13,1.0),0.70,1.0)
		if k==CRYSTAL or k==FROZEN: metallic = metallic.lerp(Color(tint,1.0),0.52)
	return metallic.lerp(m[3],lit*0.77)

# Decorations are painted at the same pitch as the existing 30 by 42 sprites.
func _dot(k: int, frame: int, x: int, y: int, c: Color) -> void:
	if x<0 or x>=W or y<0 or y>=H or mini(x,29-x)+mini(y,41-y)<3:
		return
	sheet.set_pixel(frame*W+x,k*H+y,c)


func _stamp(k: int, frame: int, x: int, y: int, rows: Array, colors: Array, turn := false) -> void:
	for j in rows.size():
		for i in len(rows[j]):
			var key: String = rows[j][i]
			if key!=".":
				var u := 29-x-i if turn else x+i
				var v := 41-y-j if turn else y+j
				_dot(k,frame,u,v,colors[int(key)])


func _star(k: int, f: int, x: int, y: int, amount: float, outline: Color) -> void:
	if amount <= 0.02: return
	_dot(k,f,x,y,Color.WHITE)
	for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
		if amount > 0.33:
			_dot(k,f,x+d.x,y+d.y,Color.WHITE if amount>0.73 else outline)
		if amount > 0.68:
			_dot(k,f,x+d.x*2,y+d.y*2,outline)
			if d.x==0: _dot(k,f,x,y+d.y*3,Color(outline,0.65))


func _ornaments(id: int, f: int) -> void:
	var m: Array = metals[id]
	var t := TAU*f/float(FRAMES)
	for k in [id,id+8,GLASS] if id==RAINBOW else [id,id+8]:
		match id:
			GILT:
				for flip in [true,false]:
					_stamp(k,f,1,23,[".0...","030..",".200.","..31.","..10.","..122",".1203",".1031",".2.1.",".1..."],m,flip)
					_stamp(k,f,6,37,["..0...","3210..",".1223."],m,flip)
				_star(k,f,4,19,cos(t),m[3])
				_star(k,f,25,23,-cos(t),m[3])
			EMBER:
				for j in 5:
					var life := fposmod(2.0*f/FRAMES+j*0.37,1.0)
					var x := (4 if j%2==0 else 25)+roundi(sin(t*2+j))
					var y := roundi(34-life*21.0)
					if life<0.78:
						_dot(k,f,x,y,Color("#fff589"))
						_dot(k,f,x,y+1,Color("#e44315"))
			RAINBOW:
				for n in 3:
					var pos: Vector2i = [Vector2i(5,24),Vector2i(23,14),Vector2i(16,3)][n]
					_star(k,f,pos.x,pos.y,cos(t-TAU*n/3.0),Color("#f7fdff"))
			SILVER:
				for flip in [true,false]:
					_stamp(k,f,1,22,[".2..","..0.","..30","..23","..02","..30",".30.",".2.."],m,flip)
					_stamp(k,f,10,38,[".0.0.","23032"],m,flip)
				_star(k,f,9,28,sin(t),m[3])
				_star(k,f,22,18,-sin(t),m[3])
			LUCKY, BLOOM:
				for flip in [true,false]:
					var greens := [Color("#134f39"), Color("#497936"),Color("#98d548"),Color("#f7fb8a")]
					_stamp(k,f,1,21,["..1..","..0..",".201.",".12.0","..121","..01.","..0..","..0..",".20..",".10.."],greens,flip)
					if id==BLOOM:
						_stamp(k,f,4,18,[".22.","2122","131.",".1.."],m,flip)
					else:
						_stamp(k,f,3,17,["133.","123.",".01.","..0."],greens,flip)
				if id==BLOOM and k<8:
					for j in 3:
						var life := fposmod(float(f)/FRAMES+j*0.38,1.0)
						var x := roundi((6 if j%2==0 else 23)+2*sin(life*TAU))
						var y := roundi(12+life*18)
						_stamp(k,f,x,y,[".3","21"],m)
				_star(k,f,24,25,cos(t),m[3])
			CRYSTAL:
				for flip in [true,false]:
					_stamp(k,f,1,23,["..2.",".32.",".312",".312",".11.","..0."],m,flip)
				_star(k,f,23,20,cos(t+0.7),m[3])
				_star(k,f,8,30,cos(t+4.0),m[3])
			FROZEN:
				for flip in [true,false]:
					_stamp(k,f,12,1,["333233323","232232222","1.32.123.",".12..13..","..1..2...",".....3..."],m,flip)
					_stamp(k,f,2,15,["3...", "23..","132.","..33","...2"],m,flip)
					_star(k,f,5 if flip else 24,23 if flip else 17,sin(t+float(int(flip))*PI),m[3])


# A distinct fire layer lets the burning hem survive other coatings.
# Keep the reverse court index in the bottom-right corner unobstructed.
func _fire(frame: int) -> void:
	var t := (TAU*frame)/FRAMES
	for x in range(1,W-1):
		var s := absf(x-14.5)
		var flame := 1.5 + pow(s/14.0,3.0)*8.0
		flame += (2.9 + 0.9*sin(3*t+x))*maxf(0,sin(1.4*x+t*2.0)) + 0.8*sin(x+t*4.0)
		if x>=19 and x<28:
			flame = minf(2.0,flame)
		for j in range(1,ceili(flame)+1):
			var heat := float(j)/maxf(2.0,flame)
			var v := Color("#fff9a7") if heat<0.29 else (Color("#ffbd23") if heat<0.54 else (Color("#ff5216") if heat<0.79 else Color("#9b1923")))
			_dot(FIRE,frame,x,41-j,v)
	for s in [0,1]:
		for i in range(12):
			var side := roundi(1.5+sin(i*0.60+t*2.0)*0.6)
			var x := side if s==0 else 29-side
			_dot(FIRE,frame,x,32-i,Color("#ff6721") if i<7 else Color("#dd2e17"))
			if i<6: _dot(FIRE,frame,x,33-i,Color("#ffd84d"))
			if i in [3,4,8]:
				_dot(FIRE,frame,x+(1 if s==0 else -1),32-i,Color("#ff8f1c"))

# Burn stages share a contour with the cut-out face. The moving front sheds
# gold sparks. When idle the edge smoulders in place, without losing paper.
func _burn_edge(row: int, frame: int, step: int, idle: bool) -> void:
	var t := float(frame)*TAU/FRAMES
	var gone := step >= Burn.GONE
	for x in W:
		var h := Burn.height_at(x,step)
		if h>=H or h==0: continue
		var heat := sin(x*0.8+t*3.0)*0.5+sin(x*1.9-t*4.0)*0.28+0.5
		var depth := 4+int(ceilf(heat*1.6))
		for d in range(depth):
			var y := h-1-d
			if y < 0: continue
			var grain := _grain(x,y)
			var c := Color("#621d21",0.35)
			if d==0:
				c=Color("#321121") if heat<0.78 else Color("#99202c")
			elif d==1:
				c=Color("#ffdd64") if heat>0.55 or not idle else Color("#f54d19")
			elif d==2:
				c=Color("#ff9630") if heat>0.57 else Color("#b02c1b")
			elif d==3:
				c=Color("#521429") if heat<0.75 else Color("#ff6424")
			else:
				c.a=0.12+grain*0.54
			sheet.set_pixel(frame*W+x,row*H+y,c)
		# Occasional small tongues, not an opaque sheet of flame.
		if heat>1.02 and h>6:
			sheet.set_pixel(frame*W+x,row*H+h-5,Color("#f64518"))
			sheet.set_pixel(frame*W+x,row*H+h-4,Color("#ffbb32"))
	if not idle and step==0: return
	for k in (7 if idle else 14):
		var life := fposmod(float(frame)*0.05+0.223*k,1.0)
		var x := posmod(11*k + 5 + roundi(sin(1.7*k+t*2.0)*1.5),W)
		var height := Burn.height_at(x,step if idle else maxi(0,step-1-floori(6*life)))
		if height==H or height<=0: continue
		var y := height - roundi(1+life*10.0)
		if not idle and step>Burn.LAST: y += roundi(life*16.0)
		if y<0 or y>=H: continue
		var fleck := Color("#ffd148") if life<0.42 else Color("#fc5720")
		if k%3==2: fleck = Color("#442034")
		fleck.a=1.0-life*life
		if gone: fleck.a *= clampf((Burn.END-step)/5.0,0,1)
		if fleck.a>0.02: sheet.set_pixel(frame*W+x,row*H+y,fleck)


# The rim follows the same silhouette down to the last scrap. Use one
# prebaked shadow per step so a vanished corner never has a square halo.
func _burn_shadow(step: int) -> void:
	if step==0 or step>=Burn.GONE: return
	var ox := 34*step+1
	var oy := SHADOW_Y+1
	for y in range(-1,H+3):
		for x in range(-1,W+3):
			var shade := Color.TRANSPARENT
			if _in_paper(x-1,y-2,step): shade = Color(0,0,0,0.35)
			if _in_paper(x,y,step) or _in_paper(x-1,y,step) or _in_paper(x+1,y,step) or _in_paper(x,y-1,step) or _in_paper(x,y+1,step):
				shade=Color("#150f24")
			if shade.a>0: sheet.set_pixel(ox+x,oy+y,shade)


func _in_paper(x: int, y: int, step: int) -> bool:
	if x<0 or x>=W or y<0 or y>=Burn.height_at(x,step): return false
	return mini(x,W-1-x)+mini(y,H-1-y)>=2


# Crystal cracks leave both printed indices on the final hand summary.
func _spent(frame: int) -> void:
	var progress := clampf(float(frame)/29.0,0,1)
	var flash := sin(PI*progress)
	for y in H:
		for x in W:
			var i := mini(x,W-1-x)
			var j := mini(y,H-1-y)
			var rim := mini(i,j)<3
			var paper := (y<11 and x<13) or (y>30 and x>17)
			var grain := _grain(x,y)
			# Radial fractures grow out from one chip, then cool.
			var p := Vector2(x-16,y-20)
			var reach := p.length()
			if reach>progress*29.0: continue
			var ink := Color(0.10,0.14,0.25,0.94 if rim else (0.12 if paper else 0.37))
			var cut := p.angle()+sin(reach*0.66)*0.05
			var line := minf(absf(sin(3.0*cut+0.25)),absf(sin(4.0*cut-1.2)))
			if line*reach<1.15 and not paper:
				ink = Color(0.81,0.99,1.0,0.65+0.35*flash)
			elif line*reach<2.8 and not paper:
				ink = Color("#314969")
			elif grain>0.94 and rim:
				ink = Color("#8ce5ff")
			_dot(SHARDS,frame,x,y,ink)


# 9x9 silhouettes pair with the matching charm illustrations. They still
# identify a finish with no motion, and four colours are enough at 1x.
func _symbols() -> void:
	var designs := [
		["..00000..",".0333220.","032111210","031232110","031333210","021232110","012111210",".0111210.","..00000.."],
		["....0....","...020...","...021.0.",".00121010",".01232210","012333210","012333210",".0123210.","..01110.."],
		["....0....","...030...","..03240..",".0322540.","032235660",".0125660.","..01660..","...060...","....0...."],
		[".000.000.","032202220","022102120","021131120",".0033300.","032131120","022101220",".0000100.",".....00.."],
		["...000...",".0032300.","032212330","032213120","032213120",".0221210.",".0321100.","..02210..","...000..."],
		["...000...","..03220..",".0012200.","032245210","032555120",".0124220.",".0321220.",".0220120.","..00.00.."],
		["...000...","..03210..",".0322110.",".0322210.","032321210",".0322100.",".022110..","..0210...","...00...."],
		["...010...",".0102010.","012232210",".0123210.","123333321",".0123210.","012232210",".0102010.","...010..."],
	]
	for k in 8:
		var colors: Array = metals[k].duplicate()
		colors[0] = Color(["#68280f","#611031","#52255d","#083f2b","#132649","#850e4c","#161359","#16476b"][k])
		colors[1] = Color(["#dd7415","#ea3115","#ee4d84","#079451","#526988","#d3266b","#3052db","#247eaf"][k])
		colors[2] = Color(["#ffd02e","#ff9a18","#ffd369","#6fe646","#c2d7f9","#ff7baf","#49ccff","#a6eeff"][k])
		colors[3] = Color("#fffdd3") if k in [GILT,EMBER,LUCKY] else Color.WHITE
		colors.append_array([Color("#77ffc5"),Color("#ffe34a"),Color("#7188ff")])
		if k==BLOOM: colors[4]=Color("#ab303c")
		for y in 9:
			for x in 9:
				var index: String = designs[k][y][x]
				if index!=".":
					sheet.set_pixel(k*10+x,GLYPHS+y,colors[int(index)])
	# A compact number print for Bloom and the three remaining Ember wins.
	var digits := [
		"111101101101111","010110010010111","111001111100111","111001111001111",
		"101101111001001","111100111001111","111100111101111","111001010010010",
		"111101111101111","111101111001111","000010111010000"
	]
	for n in digits.size():
		for i in 15:
			if digits[n][i]=="1": sheet.set_pixel(n*4+i%3,GLYPHS+10+i/3,Color.WHITE)
