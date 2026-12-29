extends Node2D

const CardFaces = preload("res://scripts/card_readout.gd")

signal play_requested
signal leave_requested
@export var show_header := true
@export var show_prompt := true
@export var autoplay := true
const HIT := 18.03
const BEAT := 0.5625
const CENTER := Vector2(320,185)
const Words := preload("res://scripts/words.gd")
var subtitle_font: FontVariation
var subtitle_label := ""
var subtitle_size := 10
var subtitle_x := PackedFloat32Array()
const KEYS := ["sky","beam","valley","trees_back","hill","trees_front","lantern","light","gate","fan","title_card","word","wings","header","subhead","keys","play","subtitle","hunt_sky","hunt_ridge","hunt_riders","hunt_subtitle","hunt_burn"]
const GOLD := Color("#f0cc60")
const AMBER := Color("#d8aa3f")
const WHITE := Color("#fff3c0")
const LILAC := Color("#b995e8")
const PURPLE := Color("#6a48a8")
const DARK := Color("#0d0a18")
const INK := Color("#080611")
const MINT := Color("#7fd6b4")
const CUTS := [0,66,83,96,113,130,147,164,181,198,215,280]
var time := 0.0
var tex: Array[Texture2D] = []
var capture := false
var overscan := Vector2.ZERO  # only background layers extend beyond the authored 640 x 360
var data := PackedFloat32Array()
var paused := false
signal hunt_revealed
var hunt_unlocked := false
var hunt_reveal := false
var hunt_age := 0.0

# Independent of the soundtrack loop and the skip-to-menu seek.
func advance_hunt(dt:float) -> void:
    if not hunt_unlocked or time < 20.75: return
    hunt_age += dt
    if hunt_reveal and hunt_age >= 3.65:
        hunt_reveal = false
        hunt_revealed.emit()

func hunt_mix() -> float:
    if not hunt_unlocked: return 0.0
    return fade(hunt_age,0.68,3.57) if hunt_reveal else 1.0

func hunt_sky(a:float) -> void:
    pic(18,320,180,1,a)
    light(513,116,190,190,Color("#ff742e"),a*(0.14+0.04*sin(hunt_age*2.0)))
    # The party enters every 27 seconds. The three horses are out of step.
    var sec := fposmod(hunt_age-2.04,27.0)
    if sec>10.0: return
    for j: int in [2,1,0]:
        var x := roundf(682.0-88.0*sec+float([0,57,101][j]))
        if x < -34 or x > 674: continue
        var beat := sec*1.28+j*0.39
        var y := roundf(111.0+float([0,-26,14][j])+18.0*sin((x-510)*0.013)+3.0*sin(TAU*beat))
        var f := floori(beat*8.0)%8
        op(20,x,y,64,48,0,Color(Color.WHITE,a),f*64,j*48,64,48)

func hunt_ash(a:float) -> void:
    pic(19,80,285,1,a)
    for r in 25:  # the cliff runs on down to the ground, its slope widening (it floated: Z, 12 Dec)
        box(0,335+r,160+roundf(r*0.7),1,Color("#110b1b"),a)
    light(103,255,9,9,Color("#ff431d"),a*(0.52+0.18*sin(3.0*hunt_age)))
    for j in 36:
        var u := fposmod(hunt_age/(2.9+0.37*(j%6))+j*0.681,1.0)
        var x := 5+(j*83)%630+u*18.0+4.0*sin(7.0*u+j)
        var y := 344-(j*39)%89-u*72.0
        box(x,y,1,1,Color("#ff8950") if j%3 else GOLD,a*sin(PI*u))
        if j%5==0: light(x,y,9,9,Color("#fd3b21"),0.39*a*sin(PI*u))

# The English subtitle and its burn are baked into the title art. For a
# translation, animate the actual letters on the same 64-frame timeline.
func layout_subtitle(text:String) -> void:
    if subtitle_label == text: return
    subtitle_label = text
    subtitle_size = 11 if Words.locale in ["zh", "ko"] else 10
    if not subtitle_font:
        subtitle_font = FontVariation.new()
        subtitle_font.base_font = preload("res://art/fonts/Signika.ttf")
        subtitle_font.fallbacks = Words.EAST_ASIAN
        subtitle_font.variation_opentype = {"weight": 650}
    subtitle_x.clear()
    var width := 0.0
    for ch in text:
        subtitle_x.append(width)
        width += subtitle_font.get_string_size(ch,HORIZONTAL_ALIGNMENT_LEFT,-1,subtitle_size).x
    var gaps := maxi(1, text.length()-1)
    var gap := minf(4.0,(78.0-width)/gaps)
    var start := 320.0 - (width + gap*gaps)*0.5
    for i in text.length():
        subtitle_x[i] = roundf(start + subtitle_x[i] + i*gap)

func translated_subtitle(alpha:float, frame:int) -> void:
    if alpha <= 0: return
    var hunt := frame >= 33
    layout_subtitle(Words.t("The Hunt" if hunt else "FAE CASINO").to_upper())
    var scale_px := maxf(1.0,get_global_transform_with_canvas().get_scale().x)
    for i in subtitle_label.length():
        var x := subtitle_x[i]
        var mid := x + subtitle_size*0.35
        var d := absf(mid - 320.0)
        var edge := (33.0 if hunt else 0.0) + d*0.53
        var burn := smoothstep(edge,edge+6.0,float(frame))
        var a := alpha * (burn if hunt else 1.0-burn)
        var heat := 4.0*burn*(1.0-burn)
        if heat > 0.0:
            light(mid,253,18,14,Color("#ff7013"),heat*alpha*0.9)
        if a>0:
            var point := Vector2(x,256)
            var colour := (WHITE if hunt else GOLD).lerp(Color("#fffce7"),heat)
            var shade := Color("#77142a") if hunt else INK
            draw_string(subtitle_font,point+Vector2.DOWN,subtitle_label[i],
                HORIZONTAL_ALIGNMENT_LEFT,-1,subtitle_size,Color(shade,a),
                TextServer.JUSTIFICATION_WORD_BOUND,TextServer.DIRECTION_AUTO,TextServer.ORIENTATION_HORIZONTAL,scale_px)
            draw_string(subtitle_font,point,subtitle_label[i],
                HORIZONTAL_ALIGNMENT_LEFT,-1,subtitle_size,Color(colour,a),
                TextServer.JUSTIFICATION_WORD_BOUND,TextServer.DIRECTION_AUTO,TextServer.ORIENTATION_HORIZONTAL,scale_px)
    if frame>=0 and frame<64:
        # Reuse the original fire. Rows 0–16 only contain embers. In the
        # text band, reveal the burned center until the English Hunt at frame 32.
        var sx := frame%8*104
        var sy := frame/8*32
        op(22,320,240.5,104,17,0,Color(Color.WHITE,alpha),sx,sy,104,17)
        if frame<32:
            var radius := frame/4 if frame<9 else floori((frame-2)*1.5)
            if radius>0:
                op(22,320,253,2*radius,8,0,Color(Color.WHITE,alpha),sx+52-radius,sy+17,2*radius,8)

func subtitle(sub:float) -> void:
    var translated := Words.locale != "en" and not capture
    if not hunt_unlocked or (hunt_reveal and hunt_age<0.6):
        if translated: translated_subtitle(sub,-1)
        else: pic(17,320,253,1,sub)
    elif hunt_reveal:
        var f := clampi(int((hunt_age-0.6)*21.5),0,63)
        var s := sin(PI*float(f)/63)
        light(320,253,128,34,Color("#ff5316"),s*0.56)
        if translated: translated_subtitle(sub,f)
        else: op(22,320,248,104,32,0,Color(Color.WHITE,sub),f%8*104,f/8*32,104,32)
    else:
        light(320,253,112,26,Color("#d32716"),sub*(0.29+0.05*cos(hunt_age*2.0)))
        if translated: translated_subtitle(sub,64)
        else: pic(21,320,253,1,sub)


func load_art() -> void:
    if tex.size(): return
    for key in KEYS:
        match key:
            "fan": tex.append(CardFaces.opening_fan())
            # The title has its own reversible Fae and Fool. Only the four outside cards come from play.
            "title_card": tex.append(preload("res://art/arcade/title/fae_fool.png"))
            _: tex.append(load("res://art/arcade/title/" + str(key) + ".png"))

func _ready() -> void:
    load_art()
    if autoplay: $Music.play()
    else: paused = true

func restart() -> void:
    time = 0
    paused = false
    $Music.play()
    queue_redraw()

func _process(delta: float) -> void:
    if paused: return
    time += delta
    advance_hunt(delta)
    if $Music.playing and not OS.has_feature("web"):
        # (in a browser the score's playback position can't be trusted: it lags or stalls after a skip, and the
        # pictures jumped and ran behind the music, Z 12 Dec. There the pictures keep their own clock, started with it.)
        var pos: float = $Music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
        if absf(pos-time) > 0.045: time = maxf(0.0,pos)
    queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        if leave_requested.get_connections().is_empty(): get_tree().quit()
        else: leave_requested.emit()
    elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
        restart()
    elif event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
        if time < 20.75:
            time = 20.75
            $Music.play(time)
            paused = false
        elif play_requested.get_connections().is_empty(): restart()
        else:
            paused = true
            $Music.stop()
            play_requested.emit()

func _draw() -> void:
    paint(time)

func op(i:int,x:float,y:float,w:float,h:float,angle:float,c:Color,sx:float=0,sy:float=0,sw:float=0,sh:float=0) -> void:
    if c.a < 0.003: return
    c.a = minf(c.a,1.0)
    if capture:
        data.append_array(PackedFloat32Array([i,x,y,w,h,angle,c.r,c.g,c.b,c.a,sx,sy,sw,sh]))
    elif i == -1: draw_rect(Rect2(x,y,w,h),c)
    elif i == -2: draw_line(Vector2(x,y),Vector2(w,h),c,-1)
    else:
        draw_set_transform(Vector2(x,y),angle)
        var rect := Rect2(-w/2,-h/2,w,h)
        if sw>0: draw_texture_rect_region(tex[i],rect,Rect2(sx,sy,sw,sh),c)
        else: draw_texture_rect(tex[i],rect,false,c)
        draw_set_transform(Vector2.ZERO)

func box(x:float,y:float,w:float,h:float,c:Color,alpha:float=1.0) -> void:
    if overscan != Vector2.ZERO and x == 0 and y == 0 and w == 640 and h == 360:
        x -= overscan.x
        y -= overscan.y
        w += overscan.x * 2
        h += overscan.y * 2
    op(-1,roundf(x),roundf(y),roundf(w),roundf(h),0,Color(c,alpha))

func ln(x:float,y:float,u:float,v:float,c:Color,alpha:float=1.0) -> void:
    op(-2,roundf(x)+0.5,roundf(y)+0.5,roundf(u)+0.5,roundf(v)+0.5,0,Color(c,alpha))

func pic(i:int,x:float,y:float,k:float=1,alpha:float=1,c:Color=Color.WHITE,ang:float=0) -> void:
    if alpha<=0 or k<=0: return
    var size := (tex[i].get_size()*k).round()
    if overscan != Vector2.ZERO and i in [0, 2, 3, 5, 18]:
        size.x += 2 * overscan.x
        if i in [0, 18]:
            size.y += 2 * overscan.y
        else:
            size.y += overscan.y
            y += overscan.y / 2.0
    var center := (Vector2(x,y)-size/2).round()+size/2
    op(i,center.x,center.y,size.x,size.y,ang,Color(c,alpha))

func light(x:float,y:float,w:float,h:float,c:Color,a:float) -> void:
    op(7,x,y,w,h,0,Color(c,a))

func spark(x:float,y:float,k:float,c:Color,a:float) -> void:
    if k<0.3 or a<=0: return
    var n := roundi(k)
    if n>1:
        light(x,y,n*6,n*6,c,0.28*a)
        ln(x-n,y,x+n,y,c,0.9*a)
        ln(x,y-n,x,y+n,c,0.9*a)
    if n>3: box(x-1,y-1,3,3,WHITE,a)
    box(x,y,1,1,Color.WHITE,a)

func gem(x:float,y:float,k:float,c:Color,a:float) -> void:
    ln(x-k,y,x,y-k,c,a)
    ln(x,y-k,x+k,y,c,a)
    ln(x+k,y,x,y+k,c,a)
    ln(x,y+k,x-k,y,c,a)

func fade(t:float,start:float,end:float) -> float:
    return smoothstep(start,end,t)

func pulse(t:float,rate:float) -> float:
    return pow(0.5+0.5*cos(t*TAU/rate),8.0)

func chrome() -> void:
    if not show_header: return
    box(0,0,640,19,Color("#1d1830"))
    box(0,18,640,2,INK)
    box(0,0,640,2,PURPLE)
    box(0,0,2,360,PURPLE)
    box(638,0,2,360,PURPLE)
    box(0,358,640,2,PURPLE)
    ln(3,2,636,2,LILAC,0.55)
    ln(3,17,636,17,LILAC,0.55)
    pic(13,45,10)
    ln(86,6,86,13,LILAC)
    var a := hunt_mix()
    pic(14,126,10,1,0.9*(1.0-fade(a,0.25,0.5)))
    pic(21,131,10,1,fade(a,0.5,0.75))
    pic(15,500,10,1,0.9)

# The settled title repeats over six turns of the Jack.
const LOOP := 27.0
const LOOP_FROM := 21.0
const OMEGA := TAU / LOOP
@export_range(0.0, 2.0, 0.05) var shaft_strength := 1.0
@export var shooting_stars := true
@export_range(0, 4, 1) var letter_bounce_px := 2

func skylight(t: float) -> void:
    var phase := t*OMEGA
    var glide := fmod(t/LOOP*2.0,1.0)*207.0
    for i in range(-2,5):
        var x := 25.0 + i*207.0 + glide
        var strength := (0.108 + 0.024*sin(phase*3.0+x*0.012))*shaft_strength
        if x > -115.0 and x < 755.0:
            pic(1,x,160,1.0,strength,Color("#c0a3fa"))
        var u := x+79.0+18.0*sin(phase*2.0)
        if u > -115.0 and u < 755.0:
            op(1,roundf(u),160,220,320,0,Color(Color("#9791e3"),strength*0.53))
    # Light drifts along the ridges on a slower horizontal path.
    for j in 3:
        var z := phase + TAU*j/3.0
        light(320.0-415.0*cos(z),245+16*sin(z*2),245,9,LILAC,0.17*shaft_strength)

func crossing(t:float, at:float, origin:Vector2, delta:Vector2, tint:Color, length:float) -> void:
    var age := (t-LOOP_FROM-at)/length
    if age<0 or age>1.36: return
    var shine := fade(age,0.0,0.13)*(1-fade(age,0.70,1.0))
    var p := origin + delta*age
    # A tapered tail leaves a few suspended sparks, then goes dark.
    for j in 55:
        var f := j/55.0
        var u := age - f*0.34
        if u<0.0 or u>1.0: continue
        var q := origin + delta*u
        var strength := (1.0-f)*(1.0-f)*fade(u,0,0.18)*(1-fade(u,0.66,1.0))
        box(q.x,q.y,1,1,tint.lerp(WHITE,pow(1-f,6)),strength)
        if j<26: box(q.x,q.y+1,1,1,tint,0.40*strength)
    for j in 7:
        var k := 0.115+j*0.106
        var life := (age-k)/0.40
        if life<0 or life>1: continue
        var q := origin + delta*k + Vector2(0,life*6+sin(j*8.0)*2)
        spark(q.x,q.y,1.0+0.9*sin(life*PI+j*2.4),tint,0.73*sin(PI*life))
    if shine>0:
        light(p.x,p.y,32,25,tint,0.47*shine)
        spark(p.x,p.y,shine*(2.1+2.0*pulse(age-0.49,1)),WHITE,shine)

func meteors(t:float) -> void:
    if not shooting_stars or t<LOOP_FROM: return
    crossing(t,2.08,Vector2(604,36),Vector2(-142,75),Color("#c7abff"),1.06)
    crossing(t,8.13,Vector2(197,43),Vector2(-152,91),Color("#94e9fa"),1.23)
    crossing(t,15.28,Vector2(627,79),Vector2(-115,68),Color("#ffd890"),0.94)

func landscape(t:float) -> void:
    # Keep the terrain locked to the pixel grid throughout the reveal.
    var a := hunt_mix()
    pic(0,320,190,1.03)
    light(225,290,630,237,Color("#cf4a86"),0.56)
    light(413,262,380,180,PURPLE,0.45)
    if a>0.0: hunt_sky(a)
    skylight(t)
    meteors(t)
    for i in 48:
        var u := i*71%612+13
        var v := i*i*37%200+24
        spark(u,v,0.55+1.9*pulse(t+i*0.71,LOOP/float(5+i%4)),LILAC if i%3 else GOLD,0.27+0.32*sin(i+t*OMEGA*3))
    pic(2,320,306,1.02,1,Color.WHITE.lerp(Color("#ff5765"),a))
    pic(3,320,305,1.10,1,Color.WHITE.lerp(Color("#ec5d66"),a))
    for i in 5:
        var mist := t*OMEGA+TAU*i/5
        var x := 320+458*sin(mist)
        var y := 306+16*cos(mist+0.21)+5*sin(mist*2.0)
        light(x,y,336,18,LILAC,0.23*shaft_strength)
        light(x+49,y+6,240,5,LILAC,0.18*shaft_strength)
    var hx := 497.0
    var hy := 300.0
    pic(4,hx,hy,1,1,Color("#dfdbea").lerp(Color("#ff5455"),a))
    var dy := hy+18
    var bright := 0.34+0.03*sin(t*OMEGA*17)+0.39*pulse(t-9.0,1.125)*(1.0-fade(t,13.5,15))
    light(hx,dy,76,83,Color("#ff9b3e"),bright)
    light(hx,dy,32,46,WHITE,bright*0.6)
    for j in 3:
        var p: Vector2 = [Vector2(-56,3),Vector2(53,-17),Vector2(84,10)][j]
        light(hx+p.x,hy+p.y,21,23,GOLD,0.25+0.09*sin(t*OMEGA*7+3*j))
    for i in 3:
        var x := 56.0+i*29+4*sin(t*OMEGA*2+i)
        var y := 221.0+(i%2)*24+5*sin(t*OMEGA*3+i*1.8)
        if i==2:
            x=575.0+5*cos(t*OMEGA*2)
            y=213.0+4*sin(t*OMEGA*3)
        pic(6,x,y,0.62,0.77)
        light(x,y,32,38,GOLD,0.25+0.08*sin(t*OMEGA*6+i))
    if a>0.0: hunt_ash(a)
    pic(5,320,288,1.11,1,Color.WHITE.lerp(Color("#ff797c"),a))
    for j in 2:
        light(11 if j==0 else 629,325,66,47,PURPLE,0.3+0.09*sin(t*OMEGA*8+j))
    for j in 21:
        var x := 21+(j*157)%600+11*sin(t*OMEGA*2+j)
        var y := 287+(j*37)%58+9*cos(t*OMEGA*3+j)
        spark(x,y,0.7+0.9*sin(t*OMEGA*5+j),GOLD,0.6)
    light(317,180,415,355,INK,0.51)
    chrome()

# Horizontal Ogham. Each pair is a family and a count of strokes.
# RUN, OR, FAE, SID. Short vowels are cut into the stem.
func inscription(x:float,y:float,angle:float,which:int,reveal:float,a:float) -> void:
    if a <= 0.005: return
    var signs: Array = [[[2,5],[3,3],[0,5]],[[3,2],[2,5]],[[0,3],[3,1],[3,4]],[[0,4],[3,5],[1,2]]][which]
    var width := 10
    for pair in signs: width += 4+int(pair[1])*4
    var axis := Vector2.from_angle(angle)
    var normal := Vector2(-axis.y,axis.x)
    var base := Vector2(x,y)-axis*(width*0.5)
    var finish := base+axis*width*reveal
    ln(base.x,base.y,finish.x,finish.y,AMBER,a*0.8)
    for s: int in [-1,1]:
        var p := base-axis*4+normal*5*s
        ln(p.x,p.y,base.x,base.y,GOLD,a)
        if reveal>0.99:
            var q := finish+axis*4+normal*5*s
            ln(q.x,q.y,finish.x,finish.y,GOLD,a)
    var k := 7
    for pair in signs:
        for n in int(pair[1]):
            var p := base+axis*k
            if k>width*reveal: return
            var q := p
            if pair[0]==0: q += normal*7
            if pair[0]==1: q -= normal*7
            if pair[0]==2:
                q -= normal*7-axis*2
                p += normal*7-axis*2
            if pair[0]==3:
                q -= normal*2
                p += normal*2
            ln(p.x,p.y,q.x,q.y,WHITE if width*reveal-k<7 else GOLD,a)
            k += 4
        k += 4
    if reveal<1: spark(finish.x,finish.y,2,LILAC,a)

func knot(x:float,y:float,s:float,c:Color,a:float) -> void:
    gem(x-s*0.58,y,s,c,a)
    gem(x+s*0.58,y,s,c,a)
    gem(x,y+s*0.58,s,c,a)
    gem(x,y-s*0.58,s,c,a)
    box(x-1,y-1,3,3,WHITE,a)

func aperture(t:float) -> void:
    var t0 := fade(t,3.47,7.51)
    var a := 1.0-fade(t,6.65,7.85)
    if t<3.48: box(0,0,640,360,INK)
    elif t<7.51:
        var size := roundi(12+(502+overscan.x+overscan.y)*t0)
        for j in range(-int(overscan.y), 360 + int(overscan.y)):
            var x := maxi(0,320+int(overscan.x)-size+absi(j-185))
            if x>0:
                box(-overscan.x,j,x,1,INK)
                box(640+overscan.x-x,j,x,1,INK)
        gem(320,185,size,GOLD,a*0.9)
        gem(320,185,size+5,LILAC,a*0.5)
    if a<=0: return
    for i in 5:
        var f := fmod(t*0.14+i*0.2,1.0)
        var r := 19.0+410*f*f
        var strength := sin(PI*f)*a
        var c := GOLD if i%2 else LILAC
        gem(320,185,r,c,0.53*strength)
        gem(320,185,r+4,c,0.19*strength)
        for j in 4:
            var p := CENTER+Vector2.from_angle(PI*j/2)*r
            gem(p.x,p.y,2+f*5,c,strength)
            spark(p.x,p.y,3,c,strength)
    var rune_alpha := fade(t,0.4,1.55)*(1.0-fade(t,4.3,5.65))
    var rv := 82+7*t
    for j in 4:
        var angle := -PI/4 if (j==0 or j==2) else PI/4
        var p := CENTER+Vector2.from_angle(-PI*0.75+PI*0.5*j)*rv
        inscription(p.x,p.y,angle,j,fade(t,0.3+j*0.28,1.5+j*0.44),rune_alpha*0.95)
    for j in 56:
        var k := fmod(t*0.17+0.618*j,1.0)
        var p := CENTER+Vector2.from_angle(2.4*j+t*0.04)*(48+300*k*k)
        box(p.x,p.y,1,1,LILAC,0.65*a*sin(k*PI))

func portal(t:float) -> void:
    var open := fade(t,8.45,9.10)
    var f := 1-fade(t,HIT-0.18,HIT+0.72)
    if f<=0: return
    var glow := pulse(t-0.15,BEAT*2.0)
    var r := 0.53+0.16*fade(t,0.1,3.4)+0.055*glow+0.37*fade(t,7.5,8.96)
    var turn := t*0.32
    light(320,185,163*r,163*r,PURPLE,0.54*f)
    for j in 2:
        var k := 46+j*13+8*sin(0.75*t+j*PI)
        for n in 4:
            var p := CENTER + Vector2.from_angle(n*PI/2+turn*(1.0 if j else -1.0))*k
            var q := CENTER + Vector2.from_angle((n+1)*PI/2+turn*(1.0 if j else -1.0))*k
            ln(p.x,p.y,q.x,q.y,GOLD if j else LILAC,0.33*f*fade(t,6,8))
            spark(p.x,p.y,1.7,GOLD,f*fade(t,6,8))
    if open>0:
        for j in 4:
            var k := fmod((t-9.0)/2.25+0.25*j+5,1)
            gem(320,185,35+112*k,LILAC,0.43*open*(1-k)*f)
    var gap := roundf(9*open+4*glow*open)
    var half := roundf(32*r)
    var h := roundf(65*r)
    op(8,320-half*0.5-gap,185,half,h,0,Color(Color.WHITE,f),0,0,32,65)
    op(8,320+(h-half)*0.5+gap,185,h-half,h,0,Color(Color.WHITE,f),32,0,33,65)
    light(320,185,55+gap*4,48+gap*6,LILAC,(0.24+0.55*open+0.18*glow)*f)
    spark(320,185,2+glow*3+open*2,WHITE,f)

func hanging(t:float) -> void:
    var a := fade(t,13.8,18.5)*(1.0-hunt_mix())
    for i in 8:
        var age := t-HIT
        var theta := age*OMEGA+i*TAU/8
        var x := 320+265*cos(theta)
        var y := 173+142*sin(theta)
        var visibility := fade(absf(x-320),166,221)*a
        var flip := cos(t*OMEGA*5+i*1.73)
        var k := 0.42+0.23*(0.5+0.5*sin(t*OMEGA*4+i))
        fan(i%4,x,y,k,sin(t*OMEGA*2+i)*0.57+theta,flip,0.27*visibility)
        if visibility>0.1: light(x,y,32,32,PURPLE,visibility*0.14)

func fan(idx:int,x:float,y:float,scale0:float,angle:float,flip:float,alpha:float) -> void:
    if alpha<0.003: return
    op(9,x,y,30*scale0*maxf(0.045,absf(flip)),42*scale0,angle,Color(Color.WHITE,alpha),(4 if flip<0 else idx)*30,0,30,42)

func deal(t:float) -> void:
    var settle := fade(t,17.2,HIT)
    var hit := t-HIT
    var bob := 1.8*sin(hit*OMEGA*9)
    var k := fade(t,17.65,18.42)
    if k>0:
        var y := 121.0
        var w := 139.0*k
        var h := 91.0*k
        for s: int in [-1,1]:
            ln(320,y-h,320+w*s,y,GOLD,k*0.86)
            ln(320+w*s,y,320,y+h,AMBER,k*0.72)
            gem(320+w*s,y,4,WHITE,k*0.9)
        knot(320,y-h+1,6,AMBER,k)
        spark(320,y-h+1,2.5+1.6*pulse(hit,4.5),WHITE,k)
    for i in 4:
        var age := t-(8.99+i*BEAT*2)
        if age<0: continue
        var f := fade(age,0.0,0.56)
        var theta := -2.73+age*1.04-i*0.41
        var dest := Vector2([194,248,392,446][i], [141,122,122,141][i]+bob)
        var open := 1.0-fade(t,16.8,17.96)
        var pos := CENTER+Vector2(171*cos(theta),88*sin(theta))*f
        pos = pos.lerp(dest,settle)
        var flip := cos(age*1.58+i*0.34)
        if i%2: flip = -flip
        var beat := floorf(maxf(0,hit-2.0)/3.375)
        var during := clampf((hit-2.0-beat*3.375-(i%2)*0.17)/0.77,0,1)
        var spin := cos(TAU*fade(during,0,1)) if int(beat)%2==i%2 else 1.0
        flip = lerpf(flip,spin,settle)
        var rot := lerpf(age*1.48+0.3*i-TAU*roundf(((HIT-8.99-i*BEAT*2)*1.48+0.3*i)/TAU),(-0.44 if i==0 else -0.17 if i==1 else 0.17 if i==2 else 0.44),settle)
        if open>0:
            for j in 9:
                var q := float(j+1)/10.0
                var prev := theta-q*0.26
                var p := CENTER+Vector2(171*cos(prev),88*sin(prev))*fade(age-q*0.2,0,0.56)
                spark(p.x+3*sin(j*2.1),p.y+3*cos(j),1.45-q,GOLD if i%2 else LILAC,open*(1-q)*0.85)
        fan(i,pos.x,pos.y,lerpf(0.1,1.53,fade(age,0,0.43)),rot,flip,1.0)
    if t<13.43: return
    var grow := fade(t,13.43,HIT)
    var rot := -4*PI*(1.0-grow)
    if hit>0:
        var flips := floorf(hit/4.5)
        rot = PI*(flips+fade(hit-flips*4.5,3.95,4.5))
    var size := 0.12+1.42*grow+0.08*pulse(hit,4.5)*settle
    var x := 320.0+sin(t*4.1)*21*grow*(1-grow)
    var y := 185.0-74*grow+settle*bob
    light(x,y,136,158,GOLD,0.19*grow)
    # The title-only Jack uses exactly twice the native court grid.
    op(10,x,y,60*size,84*size,rot,Color.WHITE)
    if hit>=0:
        spark(x-39,y-57,5*pulse(hit-0.34,4.5),WHITE,1)
        spark(x+39,y+58,4*pulse(hit-0.81,4.5),GOLD,1)

# Ten passes per loop. At rest the original text and wing anchors are unchanged.
func letter_lift(t: float, index: int) -> float:
    if t < LOOP_FROM or letter_bounce_px == 0: return 0.0
    var local := fmod(t - LOOP_FROM, LOOP / 10.0) - 0.245 - index * 0.16
    if local <= 0.0 or local >= 0.55: return 0.0
    var phase := local / 0.55
    return roundf(4.0 * phase * (1.0 - phase) * letter_bounce_px)

func wordmark(t:float) -> void:
    var age := t-HIT
    if age<0: return
    var glow := fade(age,0.05,0.45)
    light(320,231,330,107,INK,0.87*glow)
    for i in 11:
        var dt := age-0.42-i*BEAT*0.25
        if dt< -0.15: continue
        var x0 := float(CUTS[i])
        var w := float(CUTS[i+1])-x0
        var y := 225.5-17.0*(1.0-fade(dt,-0.15,0))-2.0*sin(clampf(dt/0.21,0,1)*PI)
        y -= letter_lift(t,i)
        op(11,180+x0+w/2,roundf(y-0.5)+0.5,w,47,0,Color(Color.WHITE,fade(dt,-0.15,0)),x0,0,w,47)
        if dt<0.22: spark(180+x0+w-4,y-11,3.1*(1.0-absf(dt-0.03)/0.18),WHITE,1)
    var wings := fade(age,1.49,1.96)
    pic(12,320,225.5,1,wings)
    for s: int in [-1,1]:
        var cycle := fmod(age+0.08*s,4.5)
        var v := fade(cycle,1.92,2.88)
        if v>0 and v<1:
            var x := 320+s*(96+42*v)
            var y := 226-22*v
            spark(x,y,3.7*sin(v*PI),WHITE,wings)
            light(x,y,33,24,LILAC,0.52*wings*sin(v*PI))
        spark(320+137*s,205,4*pulse(cycle-2.87,4.5),GOLD,wings)
        spark(320+126*s,242,2.7*pulse(cycle-3.17,4.5),LILAC,wings)
    spark(354,210-letter_lift(t,7),3.4*pulse(age-1.44,4.5),WHITE,wings)
    var sub := fade(age,1.55,1.98)
    subtitle(sub)
    for s: int in [-1,1]:
        ln(320+45*s,253,320+(45+30*sub)*s,253,AMBER,sub*0.9)
        gem(320+(45+30*sub)*s,253,2,GOLD,sub)
    if show_prompt:
        var ask := fade(age,2.03,2.54)
        var y := 296
        light(320,y,190,48,INK,ask*0.94)
        pic(16,320,y+1,1,ask,INK)
        pic(16,320,y,1,ask*(0.9+0.1*sin(age*OMEGA*12)))
        for s: int in [-1,1]: gem(320+s*(49+roundf(1.5*sin(age*OMEGA*12))),y,2,GOLD,ask)

func paint(t:float) -> void:
    if t>=LOOP_FROM+LOOP: t = LOOP_FROM+fmod(t-LOOP_FROM,LOOP)
    box(0,0,640,360,INK)
    if t>=3.47:
        landscape(t)
        hanging(t)
    aperture(t)
    portal(t)
    deal(t)
    var burst := t-HIT
    if burst>=0 and burst<1.6:
        light(320,143,550,444,WHITE,0.47*exp(-burst*6.0))
        for i in 2:
            gem(320,154,56+330*(burst+0.2*i),GOLD if i else LILAC,0.61*(1.0-burst/1.6))
        for i in 36:
            var p := Vector2(320,125)+Vector2.from_angle(i*2.4)*(55+pow(burst,0.68)*(61+i%6*23))
            spark(p.x,p.y,1.5+1.3*sin(i),GOLD if i%2 else LILAC,1.0-burst/1.6)
    wordmark(t)
    if t<0.84: box(0,0,640,360,Color.BLACK,1.0-fade(t,0,0.84))
