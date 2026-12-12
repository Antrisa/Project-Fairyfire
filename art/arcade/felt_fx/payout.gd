extends RefCounted

const SHEET := preload("payout_fire.png")
const GOLD := Color("#f0cc60")
const INK := Color("#100d21")

# Read the positive, displayed hand award in gold. Zero suppresses every fire pass.
static func heat(gold:int) -> int:
    if gold <= 100: return 0
    if gold < 1000: return 1
    if gold < 2000: return 2
    return 3

static func column(gold:int) -> int:
    if gold < 2000: return heat(gold)-1
    # Two native pixels of growth per thousand after 2,000, capped at 10,000.
    return 2 + floori((mini(gold,10000)-2000)/1000.0)

static func cell(gold:int, clock:float) -> Rect2:
    if gold <= 100: return Rect2()
    return Rect2(144*column(gold),48*posmod(floori(clock*16),24),144,48)

static func draw(canvas:CanvasItem, top_edge:Vector2, span:float, gold:int, clock:float, alpha:float=1.0, height:float=48.0) -> void:
    if gold <= 100 or alpha<=0.0 or span<1: return
    var h:=clampf(roundf(height),1,48)
    var w:=roundf(span)
    var at:=(top_edge-Vector2(w*0.5,h)).round()
    canvas.draw_texture_rect_region(SHEET,Rect2(at,Vector2(w,h)),cell(gold,clock),Color(1,1,1,alpha))

static func formatted(gold:int) -> String:
    var raw:=str(gold)
    var txt:="+"
    for i in raw.length():
        if i>0 and (raw.length()-i)%3==0: txt+=","
        txt+=raw[i]
    return txt

# Host adapter. Use its font, keep chip and card rules entirely in the host.
static func stamp(host, felt:Rect2, word:String, tint:Color, gold:int, clock:float, alpha:float, last_card_right:float, split:bool) -> void:
    var cv:CanvasItem=host.canvas
    var txt:=formatted(gold)
    var font:="strong"
    var sw:float=host.width(word,"micro")+13
    if sw>57:
        word="WIN"
        sw=host.width(word,"micro")+13
    var dw:float=host.width(txt,font)+16
    if sw+dw>123:
        font="micro"
        dw=host.width(txt,font)+14
    var fit:=minf(1.0,(123-sw)/dw)
    dw=ceilf(dw*fit)
    var w:=ceilf(sw+dw)
    # (Z, 12 Dec: "move to above the chip stack so its always in the same spot") one fixed place, over your chips and
    # clear of the hand and its bet label, whatever the hand's size or a split; the fire rises over the empty felt above it
    var compact:=false
    var x:=felt.position.x+6
    var y:=felt.position.y+196
    var at:=Vector2(x,y).round()
    var rect:=Rect2(at-Vector2(0,10),Vector2(w,20))
    cv.draw_set_transform(Vector2.ZERO)
    draw(cv,at+Vector2(sw+dw/2,-10),dw-6,gold,clock,alpha,17 if compact else 48)
    _payout_frame(host, rect, sw, gold, alpha)      # (Z's Win Border pack, 12 Dec)
    host.txt(at+Vector2(6,-6),word,"micro",Color(tint,alpha))
    # the number centred in the space right of the jewel (Z: "make sure the score is centered")
    var tw:float=host.width(txt,font)*fit
    var left:=sw+4.0
    var right:=w-2.0
    cv.draw_set_transform(at+Vector2(roundf(left+(right-left-tw)/2.0),-9 if font=="strong" else -6),0.0,Vector2(fit,1))
    host.txt(Vector2.ZERO,txt,font,Color(GOLD,alpha))
    cv.draw_set_transform(Vector2.ZERO)


# A beveled tab and a small jewel keyed to the existing flame tier.
static func _payout_frame(host, rect:Rect2, label_w:float, gold:int, alpha:float) -> void:
    var cv:CanvasItem = host.canvas
    var p := rect.position
    var w := rect.size.x
    var tier := heat(gold)
    var jewel:Color = [Color("#bf95ff"),Color("#ff7654"),Color("#60bcff"),Color("#e2faff")][tier]
    var shade:Color = [Color("#694895"),Color("#9c3c32"),Color("#3563ab"),Color("#779ac1")][tier]
    var tab := Color("#392458")
    var bronze := Color("#b47c39")
    for y in [3,16]:
        cv.draw_rect(Rect2(p+Vector2(1,y),Vector2(1,1)),Color(INK,alpha))
        cv.draw_rect(Rect2(p+Vector2(w-2,y),Vector2(1,1)),Color(INK,alpha))
    cv.draw_rect(Rect2(p+Vector2(2,2),Vector2(w-4,16)),Color(INK,alpha))
    for y in [1,18]:
        cv.draw_rect(Rect2(p+Vector2(3,y),Vector2(w-6,1)),Color(INK,alpha))
    cv.draw_rect(Rect2(p+Vector2(2,2),Vector2(label_w-2,16)),Color(tab,alpha))
    cv.draw_rect(Rect2(p+Vector2(4,1),Vector2(label_w-4,1)),Color("#9563ba",alpha))
    cv.draw_rect(Rect2(p+Vector2(4,18),Vector2(label_w-4,1)),Color("#694895",alpha))
    cv.draw_rect(Rect2(p+Vector2(3,0),Vector2(w-6,1)),Color(GOLD,alpha))
    cv.draw_rect(Rect2(p+Vector2(3,19),Vector2(w-6,1)),Color(bronze,alpha))
    cv.draw_rect(Rect2(p+Vector2(label_w+2,1),Vector2(w-label_w-6,1)),Color(shade,alpha))
    for i in 2:
        var x := 0.0 if i==0 else w-1
        var inward := 1.0 if i==0 else -1.0
        cv.draw_rect(Rect2(p+Vector2(x,3),Vector2(1,14)),Color(GOLD,alpha))
        cv.draw_rect(Rect2(p+Vector2(x+inward,4),Vector2(1,12)),Color(bronze,alpha))
        for j in 4:
            var u := x+inward*j
            cv.draw_rect(Rect2(p+Vector2(u,3-j),Vector2(1,1)),Color("#fff0a2",alpha))
            cv.draw_rect(Rect2(p+Vector2(u,16+j),Vector2(1,1)),Color(GOLD,alpha))
    var center := p+Vector2(label_w,9)
    cv.draw_rect(Rect2(center+Vector2(0,-8),Vector2(1,18)),Color("#d99c4e",alpha))
    for i in range(-3,4):
        var r := 3-absi(i)
        cv.draw_rect(Rect2(center+Vector2(-r,i),Vector2(2*r+1,1)),Color("#21112e",alpha))
        if r>0:
            cv.draw_rect(Rect2(center+Vector2(1-r,i),Vector2(2*r-1,1)),Color(jewel if i<=0 else shade,alpha))
    cv.draw_rect(Rect2(center+Vector2(0,-1),Vector2(1,2)),Color("#fff5cf",alpha))
