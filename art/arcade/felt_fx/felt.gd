extends RefCounted

const VALUES := [1,5,25,100,500,2500,10000,50000,250000,1000000]
const CHIPS := preload("chips.png")
const SHOE := preload("shoe.png")
const FIRE := preload("crown_fire.png")
const CUT := 12
const MAX_DISPLAY := 9999999
const SLOT := Vector2(0,17)
const HALF_CARD := Vector2(15,21)

const SHOE_LEVELS := preload("shoe_levels.png")

static func shoe_frame(remaining:int,full:int=52) -> int:
    return clampi(roundi(11.0*(1.0-float(remaining)/maxi(1,full))),0,11)

static func draw_shoe(canvas:CanvasItem,center:Vector2,remaining:int,full:int=52) -> void:
    var frame := shoe_frame(remaining,full)
    canvas.draw_texture_rect_region(SHOE_LEVELS,Rect2(center.round()-Vector2(34,22),Vector2(68,44)),Rect2(0,44*frame,68,44))

# Reserve a roll of small change once there are at least three units to trade up.
# All amounts below the visual cap have an exact chip representation.
static func counts(gold:int) -> Array[int]:
    var left := clampi(gold,0,MAX_DISPLAY)
    var counts0:Array[int] = []
    for i in 9:
        @warning_ignore("integer_division")
        var radix:int = int(VALUES[i+1])/int(VALUES[i])
        var small := left%radix
        if left>=3*radix: small+=radix
        counts0.append(small)
        @warning_ignore("integer_division")
        left=(left-small)/radix
    counts0.append(left)
    return counts0

static func rank_for(amount:int) -> int:
    for k in range(9,0,-1):
        if amount>=VALUES[k]: return k
    return 0

static func stacks(gold:int) -> Array:
    var cc := counts(gold)
    var seats:Array = []
    # Tall towers at the back. Rows are staggered to show their different rims.
    for row:int in [1,0]:
        var active:Array[int]=[]
        for k in range(row*5,row*5+5):
            if cc[k]>0: active.append(k)
        for i in active.size():
            var k:=active[i]
            var x:=roundi((i-(active.size()-1)*0.5)*16.0)+row*4
            var y:=-row*24
            if active.size()>=3: y+=absi(i-floori(active.size()*0.5))*2-4
            seats.append(Vector4i(x,y,k,cc[k]))
    return seats

static func heat(payout:int,unit:int,chain:int=0) -> int:
    var base:=maxi(1,unit)
    if payout<=0: return 0
    var tier:=4 if payout>=8*base else 3 if payout>=4*base else 2 if payout>=2*base else 1
    if payout>=1000000 or chain>=8: return 4
    if payout>=10000 or chain>=5: return maxi(tier,3)
    if payout>=1000 or chain>=3: return maxi(tier,2)
    return tier

static func fire_cell(t:float,tier:int) -> Rect2:
    return Rect2((clampi(tier,1,4)-1)*116,posmod(floori(t*16),24)*56,116,56)

static func draw_chip(canvas:CanvasItem,pt:Vector2,index:int,layer:bool=false) -> void:
    var h:=10 if layer else 11
    canvas.draw_texture_rect_region(CHIPS,Rect2(pt.round()-Vector2(7,5),Vector2(15,h)),Rect2(clampi(index,0,9)*15,0,15,h))

static func draw_stack(canvas:CanvasItem,pt:Vector2,gold:int) -> void:
    for seat:Vector4i in stacks(gold):
        for j in seat.w:
            draw_chip(canvas,pt+Vector2(seat.x,seat.y-j*3),seat.z,j>0)

static func draw_fire(canvas:CanvasItem,center:Vector2,width:float,t:float,tier:int,alpha:float) -> void:
    if tier<2 or alpha<=0.0: return
    var extent:=Vector2(roundf(width)+18,58)
    canvas.draw_texture_rect_region(FIRE,Rect2((center-Vector2(extent.x*0.5,42)).round(),extent),fire_cell(t,tier),Color(1,1,1,alpha))
